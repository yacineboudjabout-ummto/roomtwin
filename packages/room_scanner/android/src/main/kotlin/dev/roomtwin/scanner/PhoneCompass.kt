package dev.roomtwin.scanner

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager

/** Reads the direction of the phone while somebody listens. */
internal class PhoneCompass(context: Context) : CompassHostApi {
    private val sensors = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager

    override fun readings(
        latitude: Double?,
        longitude: Double?,
        sink: MessagesPigeonEventSink<Double>,
    ): AutoCloseable? {
        // Mixes the compass with the gyroscope, so it is steady.
        val sensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (sensor == null) {
            sink.endOfStream()
            return null
        }
        val correction = if (latitude == null || longitude == null) {
            0f
        } else {
            GeomagneticField(
                latitude.toFloat(), longitude.toFloat(), 0f, System.currentTimeMillis(),
            ).declination
        }
        val listener = object : SensorEventListener {
            private val rotation = FloatArray(9)
            private val angles = FloatArray(3)

            override fun onSensorChanged(event: SensorEvent) {
                SensorManager.getRotationMatrixFromVector(rotation, event.values)
                SensorManager.getOrientation(rotation, angles)
                val degrees = Math.toDegrees(angles[0].toDouble()) + correction
                sink.success((degrees + 360) % 360)
            }

            override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) = Unit
        }
        sensors.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_UI)
        return AutoCloseable { sensors.unregisterListener(listener) }
    }
}

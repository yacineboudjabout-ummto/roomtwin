package dev.roomtwin.scanner

import android.util.Log
import com.google.ar.core.Camera
import com.google.ar.core.Frame
import com.google.ar.core.TrackingState
import com.google.ar.core.exceptions.NotYetAvailableException
import java.nio.ByteBuffer

/**
 * Hands depth images to the measuring engine, which is written in Rust and
 * already loaded by Dart. Its side is `engine/ffi/src/android.rs`.
 */
internal object DepthLink {
    init {
        System.loadLibrary("roomtwin_engine")
    }

    private const val TAG = "RoomScannerDepth"
    private var lastTimestamp = 0L

    // Counted so a scan without depth can be explained from the log.
    private var sent = 0
    private var repeated = 0
    private var notReady = 0

    /** Starts counting for a new scan, and says how the last one went. */
    fun restart() {
        if (sent + repeated + notReady > 0) {
            Log.i(TAG, "sent $sent, repeated $repeated, not ready $notReady")
        }
        lastTimestamp = 0L
        sent = 0
        repeated = 0
        notReady = 0
    }

    /**
     * Sends the depth of this frame to a scan, unless it is an old image again.
     *
     * Working out depth takes longer than one camera image, so its timestamp is
     * usually a little older than the frame. ARCore has already moved the
     * distances to fit the frame, so they belong to the current camera pose.
     */
    fun send(scan: Long, frame: Frame, camera: Camera) {
        try {
            frame.acquireRawDepthImage16Bits().use { depth ->
                if (depth.timestamp == lastTimestamp) {
                    repeated++
                    return
                }
                lastTimestamp = depth.timestamp
                sent++
                frame.acquireRawDepthConfidenceImage().use { confidence ->
                    val lens = camera.textureIntrinsics
                    val scaleX = depth.width.toDouble() / lens.imageDimensions[0]
                    val scaleY = depth.height.toDouble() / lens.imageDimensions[1]
                    val pose = camera.pose
                    push(
                        scan,
                        frame.timestamp / 1e9,
                        depth.planes[0].buffer,
                        depth.planes[0].rowStride,
                        confidence.planes[0].buffer,
                        confidence.planes[0].rowStride,
                        depth.width,
                        depth.height,
                        lens.focalLength[0] * scaleX,
                        lens.focalLength[1] * scaleY,
                        lens.principalPoint[0] * scaleX,
                        lens.principalPoint[1] * scaleY,
                        pose.tx().toDouble(),
                        pose.ty().toDouble(),
                        pose.tz().toDouble(),
                        pose.qx().toDouble(),
                        pose.qy().toDouble(),
                        pose.qz().toDouble(),
                        pose.qw().toDouble(),
                    )
                }
            }
        } catch (_: NotYetAvailableException) {
            // Normal for the first seconds: depth needs movement.
            notReady++
        }
    }

    /** Tells a scan where the camera is, with every camera image. */
    fun follow(scan: Long, frame: Frame, camera: Camera) {
        val pose = camera.pose
        follow(
            scan,
            frame.timestamp / 1e9,
            camera.trackingState == TrackingState.TRACKING,
            pose.tx().toDouble(),
            pose.ty().toDouble(),
            pose.tz().toDouble(),
            pose.qx().toDouble(),
            pose.qy().toDouble(),
            pose.qz().toDouble(),
            pose.qw().toDouble(),
        )
    }

    @Suppress("LongParameterList")
    @JvmStatic
    private external fun follow(
        scan: Long,
        seconds: Double,
        isTracking: Boolean,
        x: Double,
        y: Double,
        z: Double,
        qx: Double,
        qy: Double,
        qz: Double,
        qw: Double,
    )

    @Suppress("LongParameterList")
    @JvmStatic
    private external fun push(
        scan: Long,
        seconds: Double,
        depth: ByteBuffer,
        depthStride: Int,
        confidence: ByteBuffer,
        confidenceStride: Int,
        width: Int,
        height: Int,
        focalX: Double,
        focalY: Double,
        centreX: Double,
        centreY: Double,
        x: Double,
        y: Double,
        z: Double,
        qx: Double,
        qy: Double,
        qz: Double,
        qw: Double,
    ): Boolean
}

package dev.roomtwin.scanner

import com.google.ar.core.Camera
import com.google.ar.core.Frame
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

    private var lastTimestamp = 0L

    /** Sends the depth of this frame to a scan, unless it is an old image again. */
    fun send(scan: Long, frame: Frame, camera: Camera) {
        try {
            frame.acquireRawDepthImage16Bits().use { depth ->
                // ARCore repeats the last image, moved to fit, until there is a new one.
                if (depth.timestamp != frame.timestamp || depth.timestamp == lastTimestamp) return
                lastTimestamp = depth.timestamp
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
        }
    }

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

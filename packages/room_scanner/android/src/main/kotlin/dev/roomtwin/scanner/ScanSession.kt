package dev.roomtwin.scanner

import android.app.Activity
import android.app.Application
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.os.PowerManager
import android.view.Surface
import android.view.WindowManager
import androidx.annotation.RequiresApi
import com.google.ar.core.Anchor
import com.google.ar.core.Camera
import com.google.ar.core.Config
import com.google.ar.core.Plane
import com.google.ar.core.Pose
import com.google.ar.core.Session
import com.google.ar.core.TrackingFailureReason
import com.google.ar.core.TrackingState
import com.google.ar.core.exceptions.CameraNotAvailableException
import com.google.ar.core.exceptions.NotTrackingException
import com.google.ar.core.exceptions.UnavailableException
import io.flutter.view.TextureRegistry
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * The running camera. Public methods belong to the main thread. ARCore and
 * OpenGL live on a thread of their own, so a slow image never blocks the app.
 */
internal class ScanSession(
    private val activity: Activity,
    textures: TextureRegistry,
    private val onFrame: (FrameMessage) -> Unit,
    private val onFailure: (FlutterError) -> Unit,
) {
    private val main = Handler(Looper.getMainLooper())
    private val thread = HandlerThread("room-scan").apply { start() }
    private val worker = Handler(thread.looper)
    private val producer = textures.createSurfaceProducer()
    private var isStopped = false

    // Everything below is only touched by the worker thread.
    private var renderer: CameraRenderer? = null
    private var session: Session? = null
    private var isRunning = false
    private var hasTracked = false
    private var lastTimestamp = 0L
    private val anchors = HashMap<Long, Anchor>()

    /** Places that were marked in the instant tracking was lost. */
    private val waitingAnchors = HashMap<Long, PointMessage>()
    private val planeIds = HashMap<Plane, Long>()
    private var nextPlaneId = 1L
    private var hasDepth = false
    private var depthScan: Long? = null

    @Volatile
    private var isHot = false
    private var stopWatchingHeat: () -> Unit = {}

    private val textureId: Long get() = producer.id()

    private val lifecycle = object : Application.ActivityLifecycleCallbacks {
        override fun onActivityResumed(activity: Activity) {
            if (activity === this@ScanSession.activity) worker.post(::resume)
        }

        override fun onActivityPaused(activity: Activity) {
            if (activity === this@ScanSession.activity) worker.post(::pause)
        }

        override fun onActivityCreated(activity: Activity, state: Bundle?) = Unit
        override fun onActivityStarted(activity: Activity) = Unit
        override fun onActivityStopped(activity: Activity) = Unit
        override fun onActivitySaveInstanceState(activity: Activity, state: Bundle) = Unit
        override fun onActivityDestroyed(activity: Activity) = Unit
    }

    fun start(callback: (Result<CameraMessage>) -> Unit) {
        producer.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
            override fun onSurfaceAvailable() = showOn(producer.surface)

            override fun onSurfaceCleanup() {
                // Flutter frees the surface as soon as this returns.
                val done = CountDownLatch(1)
                if (worker.post { renderer?.hide(); done.countDown() }) {
                    done.await(1, TimeUnit.SECONDS)
                }
            }
        })
        activity.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        activity.application.registerActivityLifecycleCallbacks(lifecycle)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) watchHeat()
        worker.post {
            val result = runCatching {
                CameraMessage(textureId, hasDepth = open())
            }.recoverCatching { throw it.toFlutterError() }
            main.post { callback(result) }
        }
    }

    fun resize(width: Int, height: Int) {
        if (isStopped || width <= 0 || height <= 0) return
        producer.setSize(width, height)
        showOn(producer.surface)
    }

    fun addAnchor(id: Long, at: PointMessage) {
        worker.post { waitingAnchors[id] = at }
    }

    fun removeAnchor(id: Long) {
        worker.post {
            waitingAnchors.remove(id)
            anchors.remove(id)?.detach()
        }
    }

    /** Null sends depth nowhere. */
    fun sendDepthTo(scan: Long?) {
        worker.post {
            DepthLink.restart()
            depthScan = scan
        }
    }

    fun stop(callback: () -> Unit) {
        if (isStopped) return callback()
        isStopped = true
        activity.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        activity.application.unregisterActivityLifecycleCallbacks(lifecycle)
        stopWatchingHeat()
        worker.post {
            pause()
            if (depthScan != null) DepthLink.restart()
            session?.close()
            session = null
            renderer?.release()
            renderer = null
            main.post {
                producer.release()
                thread.quitSafely()
                callback()
            }
        }
    }

    private fun showOn(surface: Surface) {
        val width = producer.width
        val height = producer.height
        @Suppress("DEPRECATION") // Its replacement needs Android 11.
        val rotation = activity.windowManager.defaultDisplay.rotation
        worker.post {
            guarded {
                val renderer = renderer ?: return@guarded
                if (!surface.isValid) return@guarded
                renderer.show(surface, width, height)
                session?.setDisplayGeometry(rotation, width, height)
            }
        }
    }

    // Worker thread

    /** True when there will be depth images. */
    private fun open(): Boolean {
        val renderer = CameraRenderer().also { renderer = it }
        val session = Session(activity).also { session = it }
        hasDepth = session.isDepthModeSupported(Config.DepthMode.AUTOMATIC)
        session.configure(
            Config(session).apply {
                planeFindingMode = Config.PlaneFindingMode.HORIZONTAL_AND_VERTICAL
                lightEstimationMode = Config.LightEstimationMode.DISABLED
                depthMode = if (hasDepth) {
                    Config.DepthMode.AUTOMATIC
                } else {
                    Config.DepthMode.DISABLED
                }
                updateMode = Config.UpdateMode.BLOCKING
            },
        )
        session.setCameraTextureName(renderer.cameraTexture)
        session.resume()
        isRunning = true
        worker.post(::nextImage)
        return hasDepth
    }

    private fun resume() = guarded {
        val session = session ?: return@guarded
        if (isRunning) return@guarded
        session.resume()
        isRunning = true
        worker.post(::nextImage)
    }

    private fun pause() {
        if (!isRunning) return
        isRunning = false
        session?.pause()
    }

    /** Waits for the next camera image, then queues itself again. */
    private fun nextImage() = guarded {
        if (!isRunning) return@guarded
        val session = session ?: return@guarded
        val frame = session.update()
        // The wait ends without a new image when the camera is slow.
        if (frame.timestamp != 0L && frame.timestamp != lastTimestamp) {
            lastTimestamp = frame.timestamp
            if (renderer?.draw(frame) == true) {
                main.post { if (!isStopped) producer.scheduleFrame() }
            }
            val camera = frame.camera
            val scan = depthScan
            if (hasDepth && scan != null && camera.trackingState == TrackingState.TRACKING) {
                DepthLink.send(scan, frame, camera)
            }
            onFrame(describe(session, camera))
        }
        worker.post(::nextImage)
    }

    private fun describe(session: Session, camera: Camera): FrameMessage {
        val isTracking = camera.trackingState == TrackingState.TRACKING
        hasTracked = hasTracked || isTracking
        if (isTracking) placeWaitingAnchors(session)
        val pose = camera.displayOrientedPose
        val lens = FloatArray(16)
        camera.getProjectionMatrix(lens, 0, 0.1f, 100f)
        return FrameMessage(
            seconds = lastTimestamp / 1e9,
            tracking = trackingOf(camera),
            position = PointMessage(
                pose.tx().toDouble(), pose.ty().toDouble(), pose.tz().toDouble(),
            ),
            qx = pose.qx().toDouble(),
            qy = pose.qy().toDouble(),
            qz = pose.qz().toDouble(),
            qw = pose.qw().toDouble(),
            centreX = (lens[8] / lens[0]).toDouble(),
            centreY = (lens[9] / lens[5]).toDouble(),
            focalX = lens[0].toDouble(),
            focalY = lens[5].toDouble(),
            planes = levelSurfaces(session),
            anchors = anchors
                .filterValues { it.trackingState == TrackingState.TRACKING }
                .map { (id, anchor) ->
                    val at = anchor.pose
                    AnchorMessage(
                        id,
                        PointMessage(at.tx().toDouble(), at.ty().toDouble(), at.tz().toDouble()),
                    )
                },
            uprights = uprightSurfaces(session),
            isHot = isHot,
        )
    }

    private fun trackingOf(camera: Camera): TrackingMessage {
        if (camera.trackingState == TrackingState.TRACKING) return TrackingMessage.GOOD
        return when (camera.trackingFailureReason) {
            TrackingFailureReason.EXCESSIVE_MOTION -> TrackingMessage.TOO_FAST
            TrackingFailureReason.INSUFFICIENT_LIGHT -> TrackingMessage.TOO_DARK
            TrackingFailureReason.INSUFFICIENT_FEATURES -> TrackingMessage.TOO_PLAIN
            else -> if (hasTracked) TrackingMessage.LOST else TrackingMessage.STARTING
        }
    }

    private fun placeWaitingAnchors(session: Session) {
        val places = waitingAnchors.entries.iterator()
        while (places.hasNext()) {
            val (id, at) = places.next()
            val pose = Pose.makeTranslation(at.x.toFloat(), at.y.toFloat(), at.z.toFloat())
            try {
                anchors.put(id, session.createAnchor(pose))?.detach()
            } catch (_: NotTrackingException) {
                // Tried again with the next image.
                return
            }
            places.remove()
        }
    }

    private fun surfaces(session: Session) =
        session.getAllTrackables(Plane::class.java)
            .filter { it.trackingState == TrackingState.TRACKING && it.subsumedBy == null }

    private fun uprightSurfaces(session: Session): List<UprightMessage> =
        surfaces(session)
            .filter { it.type == Plane.Type.VERTICAL && polygonArea(it.polygon) > 0.3 }
            .mapNotNull(::seenFromAbove)

    private fun levelSurfaces(session: Session): List<PlaneMessage> =
        surfaces(session)
            .filter { it.type != Plane.Type.VERTICAL }
            .map { plane ->
                PlaneMessage(
                    id = planeIds.getOrPut(plane) { nextPlaneId++ },
                    facesUp = plane.type == Plane.Type.HORIZONTAL_UPWARD_FACING,
                    height = plane.centerPose.ty().toDouble(),
                    area = polygonArea(plane.polygon),
                )
            }

    /** Reports a failure and lets go of the camera. */
    private inline fun guarded(action: () -> Unit) {
        try {
            action()
        } catch (@Suppress("TooGenericExceptionCaught") error: Exception) {
            isRunning = false
            onFailure(error.toFlutterError())
        }
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun watchHeat() {
        val power = activity.getSystemService(Context.POWER_SERVICE) as PowerManager
        val listener = PowerManager.OnThermalStatusChangedListener {
            isHot = it >= PowerManager.THERMAL_STATUS_SEVERE
        }
        power.addThermalStatusListener(listener)
        stopWatchingHeat = { power.removeThermalStatusListener(listener) }
    }
}

internal fun Throwable.toFlutterError() = when (this) {
    is FlutterError -> this
    is CameraNotAvailableException -> FlutterError("cameraBusy", toString())
    is UnavailableException -> FlutterError("arUnavailable", toString())
    else -> FlutterError("other", toString(), stackTraceToString())
}

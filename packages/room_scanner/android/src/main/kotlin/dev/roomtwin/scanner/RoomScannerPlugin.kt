package dev.roomtwin.scanner

import android.Manifest
import android.app.Activity
import android.app.Application
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import com.google.ar.core.ArCoreApk
import com.google.ar.core.exceptions.UnavailableDeviceNotCompatibleException
import com.google.ar.core.exceptions.UnavailableException
import com.google.ar.core.exceptions.UnavailableUserDeclinedInstallationException
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import io.flutter.view.TextureRegistry

/** Answers Dart. Everything here runs on the main thread. */
class RoomScannerPlugin :
    FlutterPlugin,
    ActivityAware,
    ScannerHostApi,
    PluginRegistry.RequestPermissionsResultListener {
    private val main = Handler(Looper.getMainLooper())
    private lateinit var context: Context
    private lateinit var textures: TextureRegistry
    private var binding: ActivityPluginBinding? = null
    private var session: ScanSession? = null
    private var answerPermission: ((Result<CameraPermission>) -> Unit)? = null

    @Volatile
    private var listener: MessagesPigeonEventSink<FrameMessage>? = null

    /** A failure nobody was listening for yet. */
    private var unheardFailure: FlutterError? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        textures = binding.textureRegistry
        ScannerHostApi.setUp(binding.binaryMessenger, this)
        CompassHostApi.setUp(binding.binaryMessenger, PhoneCompass(context))
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        ScannerHostApi.setUp(binding.binaryMessenger, null)
        CompassHostApi.setUp(binding.binaryMessenger, null)
        stop {}
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onDetachedFromActivity() {
        binding?.removeRequestPermissionsResultListener(this)
        binding = null
        answerPermission?.invoke(Result.success(CameraPermission.DENIED))
        answerPermission = null
        if (session != null) {
            fail(FlutterError("other", "The screen that used the camera was closed"))
            stop {}
        }
    }

    private fun activity(): Activity = binding?.activity ?: throw notOnScreen()

    private fun notOnScreen() = FlutterError("other", "The app is not on screen")

    // ARCore

    override fun checkSupport(callback: (Result<ArSupport>) -> Unit) {
        ArCoreApk.getInstance().checkAvailabilityAsync(context) { availability ->
            val support = when (availability) {
                ArCoreApk.Availability.SUPPORTED_INSTALLED -> ArSupport.READY
                ArCoreApk.Availability.UNSUPPORTED_DEVICE_NOT_CAPABLE -> ArSupport.UNSUPPORTED
                // Includes "unknown", without a connection. Installing finds out.
                else -> ArSupport.NEEDS_INSTALL
            }
            main.post { callback(Result.success(support)) }
        }
    }

    // Calls that answer later must hand over their errors: Pigeon does not catch
    // what they throw.

    override fun install(callback: (Result<ArSupport>) -> Unit) {
        val activity = binding?.activity ?: return callback(Result.failure(notOnScreen()))
        requestInstall(activity, isFirstTime = true) { result ->
            if (result != null) return@requestInstall callback(result)
            // The store is open now. The answer is known when the user returns.
            onNextResume(activity) {
                requestInstall(activity, isFirstTime = false) {
                    callback(it ?: Result.success(ArSupport.NEEDS_INSTALL))
                }
            }
        }
    }

    /** Answers null while the user is still installing. */
    private fun requestInstall(
        activity: Activity,
        isFirstTime: Boolean,
        answer: (Result<ArSupport>?) -> Unit,
    ) {
        val result = try {
            when (ArCoreApk.getInstance().requestInstall(activity, isFirstTime)) {
                ArCoreApk.InstallStatus.INSTALLED -> Result.success(ArSupport.READY)
                else -> null
            }
        } catch (_: UnavailableUserDeclinedInstallationException) {
            Result.success(ArSupport.NEEDS_INSTALL)
        } catch (_: UnavailableDeviceNotCompatibleException) {
            Result.success(ArSupport.UNSUPPORTED)
        } catch (error: UnavailableException) {
            Result.failure(error.toFlutterError())
        }
        answer(result)
    }

    private fun onNextResume(activity: Activity, action: () -> Unit) {
        activity.application.registerActivityLifecycleCallbacks(
            object : Application.ActivityLifecycleCallbacks {
                override fun onActivityResumed(resumed: Activity) {
                    if (resumed !== activity) return
                    activity.application.unregisterActivityLifecycleCallbacks(this)
                    action()
                }

                override fun onActivityCreated(activity: Activity, state: Bundle?) = Unit
                override fun onActivityStarted(activity: Activity) = Unit
                override fun onActivityPaused(activity: Activity) = Unit
                override fun onActivityStopped(activity: Activity) = Unit
                override fun onActivitySaveInstanceState(activity: Activity, state: Bundle) = Unit
                override fun onActivityDestroyed(activity: Activity) = Unit
            },
        )
    }

    // Permission

    private fun hasCamera() =
        context.checkSelfPermission(Manifest.permission.CAMERA) ==
            PackageManager.PERMISSION_GRANTED

    override fun requestCamera(callback: (Result<CameraPermission>) -> Unit) {
        if (hasCamera()) return callback(Result.success(CameraPermission.GRANTED))
        val activity = binding?.activity ?: return callback(Result.failure(notOnScreen()))
        answerPermission?.invoke(Result.success(CameraPermission.DENIED))
        answerPermission = callback
        activity.requestPermissions(arrayOf(Manifest.permission.CAMERA), PERMISSION_REQUEST)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != PERMISSION_REQUEST) return false
        val activity = binding?.activity
        val access = when {
            hasCamera() -> CameraPermission.GRANTED
            activity?.shouldShowRequestPermissionRationale(Manifest.permission.CAMERA) == true ->
                CameraPermission.DENIED
            else -> CameraPermission.BLOCKED
        }
        answerPermission?.invoke(Result.success(access))
        answerPermission = null
        return true
    }

    override fun openAppSettings() = activity().startActivity(
        Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", context.packageName, null),
        ),
    )

    override fun openPrivacyPolicy() = activity().startActivity(
        Intent(Intent.ACTION_VIEW, Uri.parse("https://policies.google.com/privacy")),
    )

    override fun recordingDirectory(): String? = context.getExternalFilesDir("scans")?.path

    // Scanning

    override fun start(callback: (Result<CameraMessage>) -> Unit) {
        val activity = binding?.activity ?: return callback(Result.failure(notOnScreen()))
        if (session != null) {
            return callback(Result.failure(FlutterError("other", "A scan is already running")))
        }
        unheardFailure = null
        val started = ScanSession(
            activity,
            textures,
            onFrame = { listener?.success(it) },
            onFailure = { error -> main.post { fail(error) } },
        )
        session = started
        started.start { result ->
            if (result.isSuccess) {
                callback(result)
            } else {
                stop { callback(result) }
            }
        }
    }

    private fun fail(error: FlutterError) {
        val listener = listener
        if (listener == null) {
            unheardFailure = error
        } else {
            listener.error(error.code, error.message, error.details)
        }
    }

    override fun resize(width: Long, height: Long) {
        session?.resize(width.toInt(), height.toInt())
    }

    override fun sendDepthTo(scan: Long?) {
        session?.sendDepthTo(scan)
    }

    override fun addAnchor(anchor: AnchorMessage) {
        session?.addAnchor(anchor.id, anchor.position)
    }

    override fun removeAnchor(id: Long) {
        session?.removeAnchor(id)
    }

    override fun stop(callback: (Result<Unit>) -> Unit) {
        val stopping = session ?: return callback(Result.success(Unit))
        session = null
        stopping.stop { callback(Result.success(Unit)) }
    }

    override fun frames(sink: MessagesPigeonEventSink<FrameMessage>): AutoCloseable {
        listener = sink
        unheardFailure?.let(::fail)
        unheardFailure = null
        return AutoCloseable { if (listener === sink) listener = null }
    }

    private companion object {
        const val PERMISSION_REQUEST = 7341
    }
}

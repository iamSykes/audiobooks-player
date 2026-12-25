package dev.audiobooks.audiobooks

import android.Manifest
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.view.WindowManager
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread
import kotlin.math.sqrt

// Shares its engine with the playback service, so audio goes on without a screen.
class MainActivity : AudioServiceActivity() {
    private val installStatus = "dev.audiobooks.INSTALL_STATUS"
    private var pending: MethodChannel.Result? = null
    private var shakeSink: EventChannel.EventSink? = null
    private var sensorManager: SensorManager? = null
    private var lastShakeAt = 0L

    private val shakeListener = object : SensorEventListener {
        override fun onSensorChanged(event: SensorEvent) {
            val x = event.values[0]
            val y = event.values[1]
            val z = event.values[2]
            val gForce = sqrt(x * x + y * y + z * z) / SensorManager.GRAVITY_EARTH
            val now = System.currentTimeMillis()
            if (gForce > 2.3f && now - lastShakeAt > 1500L) {
                lastShakeAt = now
                shakeSink?.success(true)
            }
        }
        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "audiobooks/update")
            .setMethodCallHandler { call, result ->
                val path = call.argument<String>("path")
                if (call.method != "install" || path == null) result.notImplemented()
                else install(File(path), result)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "audiobooks/widget")
            .setMethodCallHandler { call, result ->
                if (call.method == "update") {
                    PlaybackWidgetProvider.updateState(
                        context = this,
                        title = call.argument<String>("title") ?: "Audiobooks",
                        subtitle = call.argument<String>("subtitle") ?: "",
                        playing = call.argument<Boolean>("playing") ?: false,
                        progress = call.argument<Int>("progress") ?: 0,
                    )
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        sensorManager = getSystemService(SENSOR_SERVICE) as? SensorManager
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "audiobooks/shake")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    shakeSink = events
                    val accel = sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                    if (accel != null) {
                        sensorManager?.registerListener(
                            shakeListener, accel, SensorManager.SENSOR_DELAY_UI,
                        )
                    }
                }
                override fun onCancel(arguments: Any?) {
                    shakeSink = null
                    sensorManager?.unregisterListener(shakeListener)
                }
            })
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "audiobooks/screen")
            .setMethodCallHandler { call, result ->
                if (call.method == "keepOn") {
                    val on = call.argument<Boolean>("enabled") ?: false
                    runOnUiThread {
                        if (on) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "audiobooks/open")
            .setMethodCallHandler { call, result ->
                val path = call.argument<String>("path")
                if (call.method == "file" && path != null) {
                    try {
                        val file = File(path)
                        val ext = file.extension.lowercase()
                        val mime = MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext) ?: "*/*"
                        val uri = FileProvider.getUriForFile(this, "$packageName.files", file)
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, mime)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(intent)
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("open_failed", "No app could open this file.", null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    /** Playing and downloading also work without it, only not visibly. */
    fun askForNotifications() {
        if (Build.VERSION.SDK_INT < 33 || isFinishing || isDestroyed) return
        val wanted = Manifest.permission.POST_NOTIFICATIONS
        if (checkSelfPermission(wanted) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(arrayOf(wanted), 1)
        }
    }

    override fun onStart() {
        super.onStart()
        App.opened(this)
    }

    override fun onDestroy() {
        shakeSink = null
        sensorManager?.unregisterListener(shakeListener)
        super.onDestroy()
    }

    private fun install(apk: File, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
            startActivity(
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
            )
            result.error("permission", "Allow this app to install updates, then try again.", null)
            return
        }
        pending?.error("replaced", "Another update was started.", null)
        pending = result
        thread {
            try {
                val installer = packageManager.packageInstaller
                val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
                params.setAppPackageName(packageName)
                val id = installer.createSession(params)
                installer.openSession(id).use { session ->
                    session.openWrite("update", 0, apk.length()).use { out ->
                        apk.inputStream().use { it.copyTo(out) }
                        session.fsync(out)
                    }
                    // The system adds the outcome, so this must be changeable from Android 12 on.
                    val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                        (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
                    val callback = PendingIntent.getActivity(
                        this, id, Intent(this, MainActivity::class.java).setAction(installStatus), flags
                    )
                    session.commit(callback.intentSender)
                }
            } catch (e: Exception) {
                runOnUiThread { finish("Android could not install the update.") }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        // Another app can send this action too, but can only make us show a message or
        // open a confirmation for a session, which Android itself checks.
        if (intent.action != installStatus || pending == null) return
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                @Suppress("DEPRECATION")
                val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                if (confirm?.action == "android.content.pm.action.CONFIRM_INSTALL" ||
                    confirm?.action == "android.content.pm.action.CONFIRM_PERMISSIONS"
                ) startActivity(confirm)
                else finish("Android could not install the update.")
            }
            PackageInstaller.STATUS_SUCCESS -> finish(null)
            PackageInstaller.STATUS_FAILURE_ABORTED -> finish("The update was cancelled.")
            PackageInstaller.STATUS_FAILURE_CONFLICT ->
                finish("This update is signed differently than the installed copy. Uninstall the app once, then install the new release.")
            PackageInstaller.STATUS_FAILURE_INCOMPATIBLE ->
                finish("This update is not compatible with this device.")
            else -> finish("Android could not install the update.")
        }
    }

    private fun finish(error: String?) {
        val result = pending
        pending = null
        if (error == null) result?.success(null) else result?.error("install", error, null)
    }
}

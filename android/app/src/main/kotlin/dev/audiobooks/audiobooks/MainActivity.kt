package dev.audiobooks.audiobooks

import android.Manifest
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

// Shares its engine with the playback service, so audio goes on without a screen.
class MainActivity : AudioServiceActivity() {
    private val installStatus = "dev.audiobooks.INSTALL_STATUS"
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PlaybackHold.start(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "audiobooks/update")
            .setMethodCallHandler { call, result ->
                val path = call.argument<String>("path")
                if (call.method != "install" || path == null) result.notImplemented()
                else install(File(path), result)
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "audiobooks/background")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "askForNotifications" -> askForNotifications()
                    "downloading" -> DownloadService.show(
                        applicationContext,
                        call.argument<String>("title") ?: "",
                        call.argument<Int>("percent") ?: -1,
                    )
                    "downloaded" -> DownloadService.hide()
                    "playbackPaused" -> PlaybackHold.paused()
                    "playbackEnded" -> PlaybackHold.ended()
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                result.success(null)
            }
    }

    /** Playing and downloading also work without it, only not visibly. */
    private fun askForNotifications() {
        if (Build.VERSION.SDK_INT < 33 || isFinishing || isDestroyed) return
        val wanted = Manifest.permission.POST_NOTIFICATIONS
        if (checkSelfPermission(wanted) != PackageManager.PERMISSION_GRANTED) {
            requestPermissions(arrayOf(wanted), 1)
        }
    }

    override fun onStart() {
        super.onStart()
        DownloadService.appOpened()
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
            PackageInstaller.STATUS_FAILURE_CONFLICT, PackageInstaller.STATUS_FAILURE_INCOMPATIBLE ->
                finish("This update was not made for the copy on this phone.")
            else -> finish("Android could not install the update.")
        }
    }

    private fun finish(error: String?) {
        val result = pending
        pending = null
        if (error == null) result?.success(null) else result?.error("install", error, null)
    }
}

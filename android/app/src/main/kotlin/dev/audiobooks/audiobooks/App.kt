package dev.audiobooks.audiobooks

import android.app.Application
import android.content.Context
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.plugin.common.MethodChannel
import java.lang.ref.WeakReference

/**
 * A car or a headset can start the app without any screen. So the engine, and
 * what it needs from Android, is set up here and not in the activity.
 */
class App : Application() {
    override fun onCreate() {
        super.onCreate()
        // The one that audio_service shares between its service and the activity.
        val engine = AudioServicePlugin.getFlutterEngine(this)
        MethodChannel(engine.dartExecutor.binaryMessenger, "audiobooks/background")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "askForNotifications" -> screen?.get()?.askForNotifications()
                    "downloading" -> DownloadService.show(
                        this,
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
        PlaybackHold.start(this)
    }

    companion object {
        private var screen: WeakReference<MainActivity>? = null

        fun opened(activity: MainActivity) {
            screen = WeakReference(activity)
            DownloadService.appOpened()
        }
    }
}

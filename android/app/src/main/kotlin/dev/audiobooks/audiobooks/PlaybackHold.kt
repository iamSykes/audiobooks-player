package dev.audiobooks.audiobooks

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.IBinder
import android.util.Log
import com.ryanheise.audioservice.AudioService

/**
 * Holds on to the service of audio_service.
 *
 * It ends the engine together with its service, once no screen is left. That
 * would cut off a download. Being held, it lives as long as the process.
 *
 * But then it also never lets go of its wake lock and its notification by
 * itself, because it only does so when it ends. So that is done from here.
 */
object PlaybackHold {
    private var held = false
    private val connection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName?, service: IBinder?) {}
        override fun onServiceDisconnected(name: ComponentName?) {}
    }

    fun start(app: Context) {
        if (held) return
        held = app.bindService(
            Intent("android.media.browse.MediaBrowserService").setClass(app, AudioService::class.java),
            connection,
            Context.BIND_AUTO_CREATE,
        )
    }

    /** The phone may sleep during a pause. Playing takes the lock again. */
    fun paused() = call("releaseWakeLock")

    /** Also makes the notification an ordinary one, which can be removed. */
    fun ended() = call("exitForegroundState")

    private fun call(name: String) {
        try {
            val type = AudioService::class.java
            val service = type.getDeclaredField("instance").apply { isAccessible = true }.get(null) ?: return
            type.getDeclaredMethod(name).apply { isAccessible = true }.invoke(service)
        } catch (e: ReflectiveOperationException) {
            // Only possible after an update of audio_service.
            Log.w("Audiobooks", "audio_service has no $name any more", e)
        }
    }
}

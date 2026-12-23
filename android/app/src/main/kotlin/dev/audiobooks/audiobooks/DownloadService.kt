package dev.audiobooks.audiobooks

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/**
 * Keeps the app running while it downloads, and shows how far it is. The
 * downloading itself is done in Dart, as on Windows.
 *
 * Android ends an app that asks for this service and then does not see it go to
 * the foreground. So it is asked for once per run, and is never stopped before
 * it got there. Everything here runs on the main thread.
 */
class DownloadService : Service() {
    private var cpu: PowerManager.WakeLock? = null
    private var wifi: WifiManager.WifiLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    @Suppress("DEPRECATION")
    override fun onCreate() {
        super.onCreate()
        cpu = (getSystemService(POWER_SERVICE) as PowerManager)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "audiobooks:download")
            .apply { setReferenceCounted(false) }
        wifi = (applicationContext.getSystemService(WIFI_SERVICE) as WifiManager)
            .createWifiLock(WifiManager.WIFI_MODE_FULL_HIGH_PERF, "audiobooks:download")
            .apply { setReferenceCounted(false); acquire() }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        try {
            if (Build.VERSION.SDK_INT >= 29) {
                startForeground(ID, build(this), ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
            } else {
                startForeground(ID, build(this))
            }
        } catch (e: IllegalStateException) {
            // Not allowed right now. The download runs for as long as the app does.
            spent = true
            wanted = false
        }
        running = this
        starting = false
        if (wanted) stayAwake() else stopSelf()
        // Without the app there is nobody to download. It goes on by itself
        // when the app is opened again.
        return START_NOT_STICKY
    }

    /** Released by itself if the app ever hangs. Each update renews it. */
    private fun stayAwake() {
        cpu?.acquire(10 * 60 * 1000L)
    }

    /** Android 15 allows six hours a day, counted anew when the app is opened. */
    override fun onTimeout(startId: Int, fgsType: Int) {
        spent = true
        stopSelf()
    }

    override fun onDestroy() {
        running = null
        cpu?.let { if (it.isHeld) it.release() }
        wifi?.let { if (it.isHeld) it.release() }
        super.onDestroy()
    }

    companion object {
        private const val ID = 7301
        private const val CHANNEL = "downloads"

        private var running: DownloadService? = null
        private var starting = false
        private var wanted = false

        /** Android gives no more time until the app is opened. */
        private var spent = false
        private var title = ""
        private var percent = -1

        /** [percent] is negative while waiting for the connection. */
        fun show(app: Context, title: String, percent: Int) {
            this.title = title
            this.percent = percent
            wanted = true
            val service = running
            if (service != null) {
                if (percent >= 0) service.stayAwake()
                (app.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
                    .notify(ID, build(app))
                return
            }
            if (starting || spent) return
            val intent = Intent(app, DownloadService::class.java)
            try {
                if (Build.VERSION.SDK_INT >= 26) app.startForegroundService(intent)
                else app.startService(intent)
                starting = true
            } catch (e: IllegalStateException) {
                // Not from the background. Tried again with the next update.
            }
        }

        fun hide() {
            wanted = false
            // While it is still starting, it stops itself once it has.
            running?.stopSelf()
            running = null
        }

        fun appOpened() {
            spent = false
        }

        private fun build(context: Context): Notification {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26) {
                manager.createNotificationChannel(
                    NotificationChannel(CHANNEL, "Downloads", NotificationManager.IMPORTANCE_LOW)
                )
            }
            val open = PendingIntent.getActivity(
                context, 0,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            @Suppress("DEPRECATION")
            val builder =
                if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
                else Notification.Builder(context)
            return builder
                .setSmallIcon(android.R.drawable.stat_sys_download)
                .setContentTitle(title)
                .setContentText(if (percent < 0) "Waiting for the connection" else "Downloading, $percent%")
                .setProgress(100, maxOf(percent, 0), percent < 0)
                .setContentIntent(open)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setShowWhen(false)
                .build()
        }
    }
}

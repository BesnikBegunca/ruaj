package com.besnikbegunca.ruaj

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * - AudioServiceActivity: muzika vazhdon në sfond.
 * - Kanali "ruaj/lockscreen": luajtësi i Ruaj shfaqet mbi ekranin e kyçur.
 *   Kur ekrani fiket dhe muzika po luan, aplikacioni hapet mbi ekranin e kyçur
 *   (me lejen "Shfaq mbi aplikacionet e tjera" ose me një njoftim "full screen").
 */
class MainActivity : AudioServiceActivity() {
    companion object {
        const val EXTRA_LOCK = "ruaj_lock_screen"
        private const val LOCK_CHANNEL = "ruaj_lock_player"
        private const val LOCK_NOTIFICATION_ID = 7341

        @Volatile var musicPlaying = false
        @Volatile var pendingOpenPlayer = false
        private var receiverRegistered = false

        private fun canDrawOverlays(ctx: Context): Boolean =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(ctx)

        private fun lockIntent(ctx: Context): Intent =
            Intent(ctx, MainActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
                )
                putExtra(EXTRA_LOCK, true)
            }

        private fun postFullScreenNotification(ctx: Context) {
            val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val ch = NotificationChannel(
                    LOCK_CHANNEL,
                    "Luajtësi në ekranin e kyçur",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    setSound(null, null)
                    enableVibration(false)
                    setShowBadge(false)
                }
                nm.createNotificationChannel(ch)
            }
            val pi = PendingIntent.getActivity(
                ctx, 7, lockIntent(ctx),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val builder: Notification.Builder =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    Notification.Builder(ctx, LOCK_CHANNEL).setTimeoutAfter(10_000)
                } else {
                    @Suppress("DEPRECATION")
                    Notification.Builder(ctx).setPriority(Notification.PRIORITY_HIGH)
                }
            builder
                .setSmallIcon(ctx.applicationInfo.icon)
                .setContentTitle("Ruaj")
                .setContentText("Luajtësi")
                .setAutoCancel(true)
                .setFullScreenIntent(pi, true)
            try {
                nm.notify(LOCK_NOTIFICATION_ID, builder.build())
            } catch (_: Exception) {
            }
        }

        private fun registerScreenOffReceiver(appCtx: Context) {
            if (receiverRegistered) return
            receiverRegistered = true
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context, intent: Intent) {
                    if (!musicPlaying) return
                    if (canDrawOverlays(context)) {
                        try {
                            context.startActivity(lockIntent(context))
                        } catch (_: Exception) {
                        }
                    }
                    // Rrugë rezervë (sidomos Android 10+): njoftim "full screen".
                    postFullScreenNotification(context)
                }
            }
            val filter = IntentFilter(Intent.ACTION_SCREEN_OFF)
            if (Build.VERSION.SDK_INT >= 33) {
                appCtx.registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED)
            } else {
                appCtx.registerReceiver(receiver, filter)
            }
        }
    }

    private var channel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        registerScreenOffReceiver(applicationContext)
        handleLockIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleLockIntent(intent)
    }

    private fun handleLockIntent(intent: Intent?) {
        if (intent?.getBooleanExtra(EXTRA_LOCK, false) != true) return
        intent.removeExtra(EXTRA_LOCK)
        (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(LOCK_NOTIFICATION_ID)
        setLocked(true)
        pendingOpenPlayer = true
        channel?.invokeMethod("openPlayer", null)
    }

    private fun setLocked(on: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(on)
        } else {
            @Suppress("DEPRECATION")
            if (on) {
                window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
            } else {
                window.clearFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ruaj/lockscreen")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "showWhenLocked" -> {
                    setLocked(call.arguments as? Boolean ?: false)
                    result.success(null)
                }
                "setPlaying" -> {
                    musicPlaying = call.arguments as? Boolean ?: false
                    result.success(null)
                }
                "canDrawOverlays" -> result.success(canDrawOverlays(this))
                "openOverlaySettings" -> {
                    try {
                        startActivity(
                            Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName"))
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                    } catch (_: Exception) {
                    }
                    result.success(null)
                }
                "requestNotifications" -> {
                    if (Build.VERSION.SDK_INT >= 33 &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                    ) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4201)
                    }
                    result.success(null)
                }
                "consumeOpenPlayer" -> {
                    val v = pendingOpenPlayer
                    pendingOpenPlayer = false
                    result.success(v)
                }
                else -> result.notImplemented()
            }
        }
    }
}

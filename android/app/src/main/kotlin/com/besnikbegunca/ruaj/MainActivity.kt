package com.besnikbegunca.ruaj

import android.os.Build
import android.view.WindowManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * AudioServiceActivity: muzika vazhdon në sfond.
 * Kanali "ruaj/lockscreen": kur luajtësi është i hapur, aplikacioni shfaqet
 * mbi ekranin e kyçur, që muzika të kontrollohet pa e zhbllokuar telefonin.
 */
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ruaj/lockscreen")
            .setMethodCallHandler { call, result ->
                if (call.method == "showWhenLocked") {
                    val on = call.arguments as? Boolean ?: false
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
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}

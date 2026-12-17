package com.afrotok.afrotok

import android.net.Uri
import android.os.Bundle
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import io.flutter.plugin.common.MethodChannel
import io.flutter.embedding.engine.FlutterEngine
import com.ryanheise.audioservice.AudioServiceFragmentActivity

class AppActivity : AudioServiceFragmentActivity() {
    private val CHANNEL = "app.web.deeplynks"
    private var initialLink: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        intent?.let {
            if (Intent.ACTION_VIEW == it.action) {
                initialLink = it.data.toString()
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        FaceChannel.register(flutterEngine, this)
        FaceEngine.register(flutterEngine, this)
        registerAppIconChannel(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getInitialLink") {
                result.success(initialLink)
                initialLink = null
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.data?.let {
            flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                MethodChannel(messenger, CHANNEL).invokeMethod("onLink", it.toString())
            }
        }
    }

    // --- Icône de l'application (Noël...) : une activity-alias par icône, une seule activée à la fois ---
    // Alias « normal » = com.afrotok.afrotok.MainActivity (ancien nom du lanceur : les raccourcis déjà posés restent valables).
    private val iconAliases = mapOf(
        "default" to "com.afrotok.afrotok.MainActivity",
        "noel" to "com.afrotok.afrotok.MainActivityNoel",
        "an" to "com.afrotok.afrotok.MainActivityAn"
    )

    private fun registerAppIconChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "afrolook/app_icon").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "current" -> {
                        val active = iconAliases.entries.firstOrNull { (name, cls) ->
                            name != "default" && packageManager.getComponentEnabledSetting(ComponentName(this, cls)) == PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                        }
                        result.success(active?.key ?: "default")
                    }
                    "set" -> {
                        val name = call.argument<String>("name") ?: "default"
                        val target = iconAliases[name]
                        if (target == null) {
                            result.error("UNKNOWN_ICON", "icône inconnue : $name", null)
                        } else {
                            // on active la nouvelle AVANT de désactiver les autres : il y a toujours une icône
                            packageManager.setComponentEnabledSetting(ComponentName(this, target), PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP)
                            for ((_, cls) in iconAliases) {
                                if (cls != target) {
                                    packageManager.setComponentEnabledSetting(ComponentName(this, cls), PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP)
                                }
                            }
                            result.success(true)
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("ICON_ERROR", e.message, null)
            }
        }
    }
}

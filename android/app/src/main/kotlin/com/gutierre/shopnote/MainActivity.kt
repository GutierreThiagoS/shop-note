package com.gutierre.shopnote

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "com.gutierre.shopnote/app_icon"

        // Mesmo pacote do "namespace" do build.gradle.kts: os aliases do
        // AndroidManifest (".IconA", ".IconB"...) ficam dentro dele.
        private const val BASE = "com.gutierre.shopnote"

        // A primeira é a padrão (android:enabled="true" no manifest).
        private val ICONS = listOf("A", "B", "C", "D", "E", "F")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getIcon" -> result.success(currentIcon())
                    "setIcon" -> {
                        val name = call.argument<String>("name")
                        if (name == null || name !in ICONS) {
                            result.error("invalid_icon", "Ícone inválido: $name", null)
                        } else {
                            try {
                                setIcon(name)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("set_icon_failed", e.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun alias(name: String) = ComponentName(packageName, "$BASE.Icon$name")

    /** Qual ícone está ativo agora. */
    private fun currentIcon(): String {
        val pm = packageManager
        for (name in ICONS) {
            val state = pm.getComponentEnabledSetting(alias(name))
            val enabled = state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED ||
                (state == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT && name == ICONS.first())
            if (enabled) return name
        }
        return ICONS.first()
    }

    /** Ativa o ícone escolhido e desativa os outros. */
    private fun setIcon(name: String) {
        val pm = packageManager
        // Ativa o novo ANTES de desativar o atual, para o app nunca ficar
        // sem nenhuma entrada na tela inicial.
        pm.setComponentEnabledSetting(
            alias(name),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP,
        )
        for (other in ICONS) {
            if (other == name) continue
            pm.setComponentEnabledSetting(
                alias(other),
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP,
            )
        }
    }
}

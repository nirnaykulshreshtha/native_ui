package dev.nativeui.native_ui_kit

import android.app.Activity
import android.content.ComponentCallbacks2
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import dev.nativeui.native_ui_kit.bridge.NativeUiFlutterApi
import dev.nativeui.native_ui_kit.bridge.NativeUiHostApi
import dev.nativeui.native_ui_kit.bridge.WireApplyResult
import dev.nativeui.native_ui_kit.bridge.WireBackendKind
import dev.nativeui.native_ui_kit.bridge.WireCapabilities
import dev.nativeui.native_ui_kit.bridge.WireColors
import dev.nativeui.native_ui_kit.bridge.WireThemeContext
import dev.nativeui.native_ui_kit.bridge.WireViewConfig
import dev.nativeui.native_ui_kit.host.NativePlatformViewFactory
import dev.nativeui.native_ui_kit.renderer.ProtocolSpec
import dev.nativeui.native_ui_kit.state.NativeViewRegistry
import dev.nativeui.native_ui_kit.state.PigeonViewEventSink
import dev.nativeui.native_ui_kit.theme.resolveWireColors
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel

/**
 * Engine-scoped Flutter plugin entrypoint for `native_ui_kit`.
 */
class NativeUiPlugin : FlutterPlugin, ActivityAware, NativeUiHostApi {
    private var appContext: Context? = null
    private var engineScope: CoroutineScope? = null
    private var registry: NativeViewRegistry? = null
    private var currentActivity: Activity? = null
    private var registeredViewFactory = false

    /** Gives cached images back when the system runs low on memory. */
    private val memoryCallbacks = object : ComponentCallbacks2 {
        override fun onTrimMemory(level: Int) {
            if (level >= ComponentCallbacks2.TRIM_MEMORY_BACKGROUND) registry?.trimMemory()
        }

        @Deprecated("Replaced by onTrimMemory on newer Android versions")
        override fun onLowMemory() {
            registry?.trimMemory()
        }

        override fun onConfigurationChanged(newConfig: Configuration) = Unit
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
        val flutterApi = NativeUiFlutterApi(binding.binaryMessenger)
        val sink = PigeonViewEventSink(scope, flutterApi)
        val viewRegistry = NativeViewRegistry(
            engineId = binding.engineId,
            eventSink = sink,
        )
        engineScope = scope
        appContext = binding.applicationContext
        binding.applicationContext.registerComponentCallbacks(memoryCallbacks)
        registry = viewRegistry

        NativeUiHostApi.setUp(binding.binaryMessenger, this)
        if (!registeredViewFactory) {
            registeredViewFactory = true
            binding.platformViewRegistry.registerViewFactory(
                VIEW_TYPE,
                NativePlatformViewFactory(
                    registry = viewRegistry,
                    activityProvider = { currentActivity },
                ),
            )
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        NativeUiHostApi.setUp(binding.binaryMessenger, null)
        registry?.disposeAll()
        registry = null
        engineScope?.cancel()
        engineScope = null
        appContext?.unregisterComponentCallbacks(memoryCallbacks)
        appContext = null
        currentActivity = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        currentActivity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        currentActivity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        currentActivity = binding.activity
    }

    override fun onDetachedFromActivity() {
        currentActivity = null
    }

    override fun getCapabilities(): WireCapabilities {
        val features = buildList {
            add("material3")
            add("material3_expressive")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                add("dynamic_color")
            }
        }
        return WireCapabilities(
            backend = WireBackendKind.COMPOSE,
            backendVersion = "compose-bom:2026.09.00/material3:1.5.0",
            osVersion = "Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})",
            engineId = registry?.engineId ?: 0L,
            protocolMajor = ProtocolSpec.PROTOCOL_MAJOR,
            protocolMinor = ProtocolSpec.PROTOCOL_MINOR,
            supportedComponents = ProtocolSpec.SUPPORTED_COMPONENTS,
            supportedFeatures = features,
        )
    }

    override fun getColors(theme: WireThemeContext): WireColors {
        val context = currentActivity ?: appContext
            ?: error("NativeUiPlugin received getColors while detached from engine.")
        return resolveWireColors(context, theme)
    }

    override fun createOrUpdateView(config: WireViewConfig): WireApplyResult {
        val activeRegistry = registry
            ?: error("NativeUiPlugin received createOrUpdateView while detached from engine.")
        return activeRegistry.createOrUpdateView(config)
    }

    override fun updateViewConstraints(
        viewId: String,
        generation: Long,
        revision: Long,
        maxWidth: Double?,
        maxHeight: Double?,
    ) {
        registry?.updateConstraints(viewId, generation, revision, maxWidth, maxHeight)
    }

    override fun disposeView(viewId: String) {
        registry?.disposeView(viewId)
    }

    companion object {
        const val VIEW_TYPE = "dev.nativeui.native_ui_kit/view"
    }
}

package dev.nativeui.native_ui_kit.host

import android.app.Activity
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.view.View
import android.widget.FrameLayout
import androidx.activity.OnBackPressedDispatcher
import androidx.activity.OnBackPressedDispatcherOwner
import androidx.activity.findViewTreeOnBackPressedDispatcherOwner
import androidx.activity.setViewTreeOnBackPressedDispatcherOwner
import androidx.compose.ui.platform.AbstractComposeView
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.ViewCompositionStrategy
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.LifecycleRegistry
import androidx.lifecycle.findViewTreeLifecycleOwner
import androidx.lifecycle.setViewTreeLifecycleOwner
import androidx.savedstate.SavedStateRegistry
import androidx.savedstate.SavedStateRegistryController
import androidx.savedstate.SavedStateRegistryOwner
import androidx.savedstate.findViewTreeSavedStateRegistryOwner
import androidx.savedstate.setViewTreeSavedStateRegistryOwner
import dev.nativeui.native_ui_kit.state.NativeViewRegistry
import dev.nativeui.native_ui_kit.state.NativeViewState
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

private class HostViewCompositionStrategy : ViewCompositionStrategy {
    private var disposeAction: (() -> Unit)? = null
    private var disposed = false

    override fun installFor(view: AbstractComposeView): () -> Unit {
        disposeAction = { view.disposeComposition() }
        return { disposeAction = null }
    }

    fun disposeComposition() {
        if (disposed) return
        disposed = true
        disposeAction?.invoke()
        disposeAction = null
    }
}

private class HostFallbackOwners(
    hostLifecycleOwner: LifecycleOwner?,
) : LifecycleOwner, SavedStateRegistryOwner {
    private val lifecycleRegistry = LifecycleRegistry(this)
    private val savedStateController = SavedStateRegistryController.create(this)
    private var attached = false
    private var destroyed = false
    private var observedHost: LifecycleOwner? = null

    private val hostObserver = object : DefaultLifecycleObserver {
        override fun onStart(owner: LifecycleOwner) = syncToState(Lifecycle.State.STARTED)
        override fun onResume(owner: LifecycleOwner) = syncToState(Lifecycle.State.RESUMED)
        override fun onPause(owner: LifecycleOwner) = syncToState(Lifecycle.State.STARTED)
        override fun onStop(owner: LifecycleOwner) = syncToState(Lifecycle.State.CREATED)
        override fun onDestroy(owner: LifecycleOwner) = destroy()
    }

    init {
        savedStateController.performAttach()
        savedStateController.performRestore(Bundle())
        lifecycleRegistry.currentState = Lifecycle.State.CREATED
        attachHost(hostLifecycleOwner)
    }

    override val lifecycle: Lifecycle get() = lifecycleRegistry
    override val savedStateRegistry: SavedStateRegistry get() = savedStateController.savedStateRegistry

    fun attachHost(hostLifecycleOwner: LifecycleOwner?) {
        if (destroyed || observedHost === hostLifecycleOwner) return
        observedHost?.lifecycle?.removeObserver(hostObserver)
        observedHost = hostLifecycleOwner
        hostLifecycleOwner?.lifecycle?.addObserver(hostObserver)
        if (attached) {
            syncToState(hostLifecycleOwner?.lifecycle?.currentState ?: Lifecycle.State.RESUMED)
        }
    }

    fun onAttached() {
        if (destroyed) return
        attached = true
        syncToState(observedHost?.lifecycle?.currentState ?: Lifecycle.State.RESUMED)
    }

    fun onDetached() {
        if (destroyed) return
        attached = false
        syncToState(Lifecycle.State.CREATED)
    }

    fun destroy() {
        if (destroyed) return
        destroyed = true
        observedHost?.lifecycle?.removeObserver(hostObserver)
        observedHost = null
        lifecycleRegistry.currentState = Lifecycle.State.DESTROYED
    }

    private fun syncToState(state: Lifecycle.State) {
        if (destroyed) return
        val clamped = if (!attached && state.isAtLeast(Lifecycle.State.STARTED)) {
            Lifecycle.State.CREATED
        } else {
            state
        }
        if (clamped != Lifecycle.State.DESTROYED && lifecycleRegistry.currentState != clamped) {
            lifecycleRegistry.currentState = clamped
        }
    }
}

/** Stands in for an activity that has no lifecycle of its own. */
private class ResumedOwner : LifecycleOwner {
    private val registry = LifecycleRegistry(this).apply { currentState = Lifecycle.State.RESUMED }
    override val lifecycle: Lifecycle get() = registry
}

/**
 * Lets components such as menus handle the back gesture. `FlutterActivity` has
 * no dispatcher, and Compose's `BackHandler` requires one.
 */
private class HostBackOwner(owner: LifecycleOwner) : OnBackPressedDispatcherOwner, LifecycleOwner by owner {
    override val onBackPressedDispatcher = OnBackPressedDispatcher(null)
}

internal class ComposeContainer(
    context: Context,
    private val activityProvider: () -> Activity?,
) : FrameLayout(context) {
    private val compositionStrategy = HostViewCompositionStrategy()
    val composeView: ComposeView = ComposeView(context).apply {
        layoutParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT)
        setViewCompositionStrategy(compositionStrategy)
    }

    private var fallbackOwners: HostFallbackOwners? = null
    private var hostActivity: Activity? = null

    init {
        clipChildren = false
        clipToPadding = false
        ensureViewTreeOwners()
        addView(composeView)
    }

    override fun onAttachedToWindow() {
        ensureViewTreeOwners()
        ensureWindowOwner()
        ensureBackOwner()
        val activity = activityProvider()
        if (hostActivity != null && hostActivity !== activity) {
            // The old window's recomposer stopped with its activity.
            composeView.disposeComposition()
        }
        hostActivity = activity
        super.onAttachedToWindow()
        fallbackOwners?.onAttached()
    }

    override fun onDetachedFromWindow() {
        fallbackOwners?.onDetached()
        super.onDetachedFromWindow()
    }

    fun disposeHost() {
        compositionStrategy.disposeComposition()
        fallbackOwners?.destroy()
        fallbackOwners = null
        hostActivity = null
        removeAllViews()
    }

    /**
     * Compose drives every view of a window from one recomposer and looks for
     * its lifecycle on the window's content view. `FlutterActivity` is a
     * lifecycle owner but does not register itself there.
     */
    private fun ensureWindowOwner() {
        var content: View = this
        while (true) {
            val parent = content.parent as? View ?: break
            if (parent.id == android.R.id.content) break
            content = parent
        }
        if (content.findViewTreeLifecycleOwner() == null) {
            content.setViewTreeLifecycleOwner(activityProvider() as? LifecycleOwner ?: ResumedOwner())
        }
    }

    private fun ensureBackOwner() {
        if (findViewTreeOnBackPressedDispatcherOwner() != null) return
        val owner = HostBackOwner(findViewTreeLifecycleOwner() ?: return)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            activityProvider()?.onBackInvokedDispatcher?.let(owner.onBackPressedDispatcher::setOnBackInvokedDispatcher)
        }
        setViewTreeOnBackPressedDispatcherOwner(owner)
    }

    private fun ensureViewTreeOwners() {
        val viewTreeLifecycle = findViewTreeLifecycleOwner()
        val viewTreeSavedState = findViewTreeSavedStateRegistryOwner()
        if (viewTreeLifecycle != null && viewTreeSavedState != null) return

        val hostLifecycle = activityProvider() as? LifecycleOwner
        val owners = fallbackOwners ?: HostFallbackOwners(hostLifecycle).also {
            fallbackOwners = it
        }
        owners.attachHost(hostLifecycle)

        if (viewTreeLifecycle == null) setViewTreeLifecycleOwner(owners)
        if (viewTreeSavedState == null) setViewTreeSavedStateRegistryOwner(owners)
    }
}

internal class NativePlatformViewFactory(
    private val registry: NativeViewRegistry,
    private val activityProvider: () -> Activity?,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        @Suppress("UNCHECKED_CAST")
        val params = args as? Map<String, Any?>
        val logicalViewId = (params?.get("viewId") as? String)?.takeIf { it.isNotBlank() }
            ?: "unknown_view_$viewId"
        val state = registry.getOrCreate(logicalViewId)
        return NativePlatformView(
            context = context,
            logicalViewId = logicalViewId,
            viewState = state,
            registry = registry,
            activityProvider = activityProvider,
        )
    }
}

private class NativePlatformView(
    context: Context,
    private val logicalViewId: String,
    viewState: NativeViewState,
    private val registry: NativeViewRegistry,
    activityProvider: () -> Activity?,
) : PlatformView {
    private val container = ComposeContainer(context, activityProvider)
    private var disposed = false

    init {
        container.composeView.setContent {
            NativeRoot(viewState = viewState)
        }
    }

    override fun getView(): View = container

    override fun onFlutterViewAttached(flutterView: View) {
        container.requestLayout()
    }

    override fun onFlutterViewDetached() = Unit

    override fun dispose() {
        if (disposed) return
        disposed = true
        container.disposeHost()
        registry.disposeView(logicalViewId)
    }
}

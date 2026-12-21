package dev.nativeui.native_ui_kit.state

import android.os.Build
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import dev.nativeui.native_ui_kit.assets.NativeImageLoader
import dev.nativeui.native_ui_kit.bridge.*
import dev.nativeui.native_ui_kit.renderer.ProtocolSpec
import dev.nativeui.native_ui_kit.renderer.ValidationOutcome
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import kotlin.math.abs

interface NativeViewEventSink {
    fun sendEvent(event: WireViewEvent)

    fun sendMeasuredSizeChanged(
        viewId: String,
        generation: Long,
        revision: Long,
        width: Double,
        height: Double,
    )

    fun sendDiagnostic(diagnostic: WireDiagnostic)
}

class PigeonViewEventSink(
    private val scope: CoroutineScope,
    private val flutterApi: NativeUiFlutterApi,
) : NativeViewEventSink {
    override fun sendEvent(event: WireViewEvent) {
        scope.launch {
            runCatching { flutterApi.onViewEvent(event) }
        }
    }

    override fun sendMeasuredSizeChanged(
        viewId: String,
        generation: Long,
        revision: Long,
        width: Double,
        height: Double,
    ) {
        scope.launch {
            runCatching {
                flutterApi.onMeasuredSizeChanged(viewId, generation, revision, width, height)
            }
        }
    }

    override fun sendDiagnostic(diagnostic: WireDiagnostic) {
        scope.launch {
            runCatching {
                flutterApi.onDiagnostic(diagnostic)
            }
        }
    }
}

class NativeViewState(
    val viewId: String,
    private val eventSink: NativeViewEventSink,
    internal val images: NativeImageLoader = NativeImageLoader(),
) {
    var config by mutableStateOf<WireViewConfig?>(null)
        private set
    var constraintMaxWidthDp by mutableStateOf<Double?>(null)
        private set
    var constraintMaxHeightDp by mutableStateOf<Double?>(null)
        private set
    var constraintRevision by mutableLongStateOf(0L)
        private set

    private var appliedGeneration = 0L
    private var appliedRevision = 0L
    private var eventSequence = 0L
    private var lastReportedWidthDp: Double? = null
    private var lastReportedHeightDp: Double? = null
    @Volatile
    var disposed = false
        private set

    fun applyConfig(next: WireViewConfig): WireApplyResult {
        if (disposed) {
            return WireApplyResult(
                accepted = false,
                errorCode = WireDiagnosticCode.LIFECYCLE_MISUSE,
                errorMessage = "Native view $viewId was already disposed.",
            )
        }
        if (next.generation < appliedGeneration) {
            return WireApplyResult(
                accepted = false,
                errorCode = WireDiagnosticCode.STALE_VIEW_OR_EVENT,
                errorMessage = "Stale generation ${next.generation} < $appliedGeneration.",
            )
        }
        if (next.generation == appliedGeneration && next.revision <= appliedRevision) {
            return WireApplyResult(
                accepted = false,
                errorCode = WireDiagnosticCode.STALE_VIEW_OR_EVENT,
                errorMessage = "Non-monotonic revision ${next.revision} <= $appliedRevision.",
            )
        }

        if (next.generation > appliedGeneration) {
            appliedGeneration = next.generation
            lastReportedWidthDp = null
            lastReportedHeightDp = null
        }
        appliedRevision = next.revision
        constraintRevision = next.revision
        constraintMaxWidthDp = next.maxConstraintWidth
        constraintMaxHeightDp = next.maxConstraintHeight
        val current = config
        config = if (next.ackedEventSequence < eventSequence && current != null) {
            // Dart built this before it handled our latest event, so its
            // controlled values are older than what the user just chose.
            next.copy(props = next.props.keepingControlledValues(current.props))
        } else {
            next
        }
        return WireApplyResult(accepted = true)
    }

    fun applyConstraints(
        generation: Long,
        revision: Long,
        maxWidthDp: Double?,
        maxHeightDp: Double?,
    ) {
        if (disposed) return
        if (generation != appliedGeneration || revision < appliedRevision) return
        appliedRevision = revision
        constraintRevision = revision
        constraintMaxWidthDp = maxWidthDp
        constraintMaxHeightDp = maxHeightDp
    }

    /** Sends a user event to Dart unless the view is disposed or not interactive. */
    fun emit(payload: WireEventPayload) {
        if (disposed) return
        val current = config ?: return
        if (!current.enabled || current.actionId.isEmpty()) return
        eventSequence += 1L
        eventSink.sendEvent(
            WireViewEvent(
                viewId = viewId,
                generation = current.generation,
                revision = current.revision,
                eventSequence = eventSequence,
                actionId = current.actionId,
                payload = payload,
            ),
        )
    }

    /** Shows the user's choice at once. Dart confirms or reverts it in its reply. */
    fun selectDestination(index: Int) {
        val current = config ?: return
        val props = current.props as? WireDestinationsProps ?: return
        config = current.copy(props = props.copy(selectedIndex = index.toLong()))
        emit(WireItemPressedEvent(index.toLong()))
    }

    fun toggleRow(index: Int, value: Boolean) {
        val current = config ?: return
        val props = current.props as? WireListSectionProps ?: return
        if (index !in props.rows.indices) return
        val rows = props.rows.mapIndexed { i, row -> if (i == index) row.copy(value = value) else row }
        config = current.copy(props = props.copy(rows = rows))
        emit(WireItemToggledEvent(index.toLong(), value))
    }

    /** Applies a user's change at once, then tells Dart about it. */
    private inline fun <reified P : WireComponentProps> change(event: WireEventPayload, update: (P) -> P) {
        val current = config ?: return
        val props = current.props as? P ?: return
        if (!current.enabled) return
        config = current.copy(props = update(props))
        emit(event)
    }

    fun setToggle(value: Boolean?) = change<WireToggleProps>(WireToggledEvent(value)) { it.copy(value = value) }

    fun setIconToggle(value: Boolean) =
        change<WireIconButtonProps>(WireToggledEvent(value)) { it.copy(selected = value) }

    fun setRange(phase: WireChangePhase, start: Double, end: Double?) {
        // The end of a drag must report the last value, not the one the view was
        // composed with.
        val current = (config?.props as? WireSliderProps)?.takeIf { phase == WireChangePhase.END }
        val from = current?.start ?: start
        val to = if (current != null) current.end else end
        change<WireSliderProps>(WireRangeEvent(phase, from, to)) { it.copy(start = from, end = to) }
    }

    fun setStepper(value: Double) =
        change<WireStepperProps>(WireRangeEvent(WireChangePhase.CHANGE, value)) { it.copy(value = value) }

    fun selectOption(index: Int) =
        change<WirePickerProps>(WireItemPressedEvent(index.toLong())) { it.copy(selectedIndex = index.toLong()) }

    fun pressGroupItem(index: Int) = change<WireButtonGroupProps>(WireItemPressedEvent(index.toLong())) {
        if (it.selection == WireGroupSelection.SINGLE) it.copy(selected = listOf(index.toLong())) else it
    }

    fun toggleGroupItem(index: Int, value: Boolean) =
        change<WireButtonGroupProps>(WireItemToggledEvent(index.toLong(), value)) {
            val others = it.selected - index.toLong()
            it.copy(selected = if (value) others + index.toLong() else others)
        }

    fun setText(text: String) = change<WireTextFieldProps>(WireTextChangedEvent(text)) { it.copy(text = text) }

    fun setFocused(focused: Boolean) {
        if ((config?.props as? WireTextFieldProps)?.focused == focused) return
        change<WireTextFieldProps>(WireFocusEvent(focused)) { it.copy(focused = focused) }
    }

    fun setDates(start: Long?, end: Long?) =
        change<WireDateProps>(WireDateEvent(start, end)) { it.copy(startMs = start, endMs = end) }

    fun pressItem(index: Int) = emit(WireItemPressedEvent(index.toLong()))

    fun reportMeasuredSize(widthDp: Double, heightDp: Double) {
        if (disposed) return
        val current = config ?: return
        if (!widthDp.isFinite() || !heightDp.isFinite() || widthDp <= 0.0 || heightDp <= 0.0) {
            return
        }
        val prevW = lastReportedWidthDp
        val prevH = lastReportedHeightDp
        if (prevW != null && prevH != null &&
            abs(prevW - widthDp) < 0.5 && abs(prevH - heightDp) < 0.5
        ) {
            return
        }
        lastReportedWidthDp = widthDp
        lastReportedHeightDp = heightDp
        val rev = maxOf(appliedRevision, constraintRevision)
        eventSink.sendMeasuredSizeChanged(
            viewId = viewId,
            generation = current.generation,
            revision = rev,
            width = widthDp,
            height = heightDp,
        )
    }

    fun markDisposed() {
        disposed = true
        config = null
    }
}

/** Copies the values native may have changed optimistically from [current]. */
internal fun WireComponentProps.keepingControlledValues(current: WireComponentProps): WireComponentProps = when {
    this is WireDestinationsProps && current is WireDestinationsProps &&
        current.selectedIndex.toInt() in items.indices -> copy(selectedIndex = current.selectedIndex)
    this is WireListSectionProps && current is WireListSectionProps && rows.size == current.rows.size ->
        copy(rows = rows.mapIndexed { i, row -> row.copy(value = current.rows[i].value) })
    this is WireToggleProps && current is WireToggleProps -> copy(value = current.value)
    this is WireIconButtonProps && current is WireIconButtonProps && selected != null ->
        copy(selected = current.selected)
    this is WireSliderProps && current is WireSliderProps && current.start >= min &&
        (current.end ?: current.start) <= max && (end == null) == (current.end == null) ->
        copy(start = current.start, end = current.end)
    this is WireStepperProps && current is WireStepperProps && current.value in min..max ->
        copy(value = current.value)
    this is WirePickerProps && current is WirePickerProps && current.selectedIndex < options.size ->
        copy(selectedIndex = current.selectedIndex)
    this is WireButtonGroupProps && current is WireButtonGroupProps && items.size == current.items.size ->
        copy(selected = current.selected)
    this is WireTextFieldProps && current is WireTextFieldProps ->
        copy(text = current.text, focused = current.focused)
    this is WireDateProps && current is WireDateProps -> copy(startMs = current.startMs, endMs = current.endMs)
    else -> this
}

class NativeViewRegistry(
    val engineId: Long,
    private val eventSink: NativeViewEventSink,
) {
    private val lock = Any()
    private val images = NativeImageLoader()
    private val views = mutableMapOf<String, NativeViewState>()
    private var registryDisposed = false

    fun getOrCreate(viewId: String): NativeViewState {
        synchronized(lock) {
            return views.getOrPut(viewId) { NativeViewState(viewId, eventSink, images) }
        }
    }

    fun createOrUpdateView(config: WireViewConfig): WireApplyResult {
        if (registryDisposed) {
            return WireApplyResult(
                accepted = false,
                errorCode = WireDiagnosticCode.LIFECYCLE_MISUSE,
                errorMessage = "NativeViewRegistry for engine $engineId is disposed.",
            )
        }
        when (val validation = ProtocolSpec.validateViewConfig(config)) {
            is ValidationOutcome.Invalid -> {
                eventSink.sendDiagnostic(
                    WireDiagnostic(
                        viewId = config.viewId,
                        code = validation.code,
                        message = validation.message,
                        platformVersion = osVersionString(),
                    ),
                )
                return WireApplyResult(
                    accepted = false,
                    errorCode = validation.code,
                    errorMessage = validation.message,
                )
            }
            ValidationOutcome.Valid -> Unit
        }
        val state = getOrCreate(config.viewId)
        val result = state.applyConfig(config)
        if (!result.accepted) {
            eventSink.sendDiagnostic(
                WireDiagnostic(
                    viewId = config.viewId,
                    code = result.errorCode ?: WireDiagnosticCode.RENDERER_FAILURE,
                    message = result.errorMessage ?: "Failed to apply view config.",
                    platformVersion = osVersionString(),
                ),
            )
        }
        return result
    }

    fun updateConstraints(
        viewId: String,
        generation: Long,
        revision: Long,
        maxWidth: Double?,
        maxHeight: Double?,
    ) {
        if (registryDisposed) return
        val state = synchronized(lock) { views[viewId] } ?: return
        state.applyConstraints(generation, revision, maxWidth, maxHeight)
    }

    fun disposeView(viewId: String) {
        val removed = synchronized(lock) { views.remove(viewId) }
        removed?.markDisposed()
    }

    fun trimMemory() = images.clear()

    fun disposeAll() {
        val snapshot: List<NativeViewState>
        synchronized(lock) {
            registryDisposed = true
            snapshot = views.values.toList()
            views.clear()
        }
        snapshot.forEach { it.markDisposed() }
        images.clear()
    }

    fun activeViewCount(): Int = synchronized(lock) { views.size }

    private fun osVersionString(): String =
        "Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})"
}

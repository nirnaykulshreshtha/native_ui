package dev.nativeui.native_ui_kit

import dev.nativeui.native_ui_kit.bridge.WireAndroidBorderStroke
import dev.nativeui.native_ui_kit.bridge.WireAndroidButtonElevation
import dev.nativeui.native_ui_kit.bridge.WireAndroidButtonOptions
import dev.nativeui.native_ui_kit.bridge.WireAndroidButtonShape
import dev.nativeui.native_ui_kit.bridge.WireAndroidButtonSize
import dev.nativeui.native_ui_kit.bridge.WireAndroidButtonStyle
import dev.nativeui.native_ui_kit.bridge.WireAndroidMotionScheme
import dev.nativeui.native_ui_kit.bridge.WireBrightnessOverride
import dev.nativeui.native_ui_kit.bridge.WireButtonIconPosition
import dev.nativeui.native_ui_kit.bridge.WireButtonProps
import dev.nativeui.native_ui_kit.bridge.WireButtonVariant
import dev.nativeui.native_ui_kit.bridge.WireDiagnostic
import dev.nativeui.native_ui_kit.bridge.WireDiagnosticCode
import dev.nativeui.native_ui_kit.bridge.WireEdgeInsets
import dev.nativeui.native_ui_kit.bridge.WireIconToken
import dev.nativeui.native_ui_kit.bridge.WirePressedEvent
import dev.nativeui.native_ui_kit.bridge.WireTextDirection
import dev.nativeui.native_ui_kit.bridge.WireThemeContext
import dev.nativeui.native_ui_kit.bridge.WireViewConfig
import dev.nativeui.native_ui_kit.bridge.WireViewEvent
import dev.nativeui.native_ui_kit.components.emitPressed
import dev.nativeui.native_ui_kit.renderer.ProtocolSpec
import dev.nativeui.native_ui_kit.renderer.ValidationOutcome
import dev.nativeui.native_ui_kit.state.NativeViewRegistry
import dev.nativeui.native_ui_kit.state.NativeViewEventSink
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertNotSame
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

internal class RecordingEventSink : NativeViewEventSink {
    data class SizeRecord(
        val viewId: String,
        val generation: Long,
        val revision: Long,
        val width: Double,
        val height: Double,
    )

    val events = mutableListOf<WireViewEvent>()
    val sizes = mutableListOf<SizeRecord>()
    val diagnostics = mutableListOf<WireDiagnostic>()

    override fun sendEvent(event: WireViewEvent) {
        events.add(event)
    }

    override fun sendMeasuredSizeChanged(
        viewId: String,
        generation: Long,
        revision: Long,
        width: Double,
        height: Double,
    ) {
        sizes.add(SizeRecord(viewId, generation, revision, width, height))
    }

    override fun sendDiagnostic(diagnostic: WireDiagnostic) {
        diagnostics.add(diagnostic)
    }
}

internal fun makeConfig(
    protocolMajor: Long = ProtocolSpec.PROTOCOL_MAJOR,
    viewId: String = "btn_1_1",
    generation: Long = 1L,
    revision: Long = 1L,
    actionId: String = "act_1_1",
    label: String? = "Continue",
    icon: WireIconToken? = null,
    enabled: Boolean = true,
    loading: Boolean = false,
    fontScale: Double = 1.0,
    maxConstraintWidth: Double? = null,
    androidOptions: WireAndroidButtonOptions? = null,
): WireViewConfig {
    return WireViewConfig(
        protocolMajor = protocolMajor,
        protocolMinor = ProtocolSpec.PROTOCOL_MINOR,
        viewId = viewId,
        generation = generation,
        revision = revision,
        actionId = actionId,
        enabled = enabled,
        ackedEventSequence = 0L,
        fillWidth = false,
        fillHeight = false,
        maxConstraintWidth = maxConstraintWidth,
        theme = WireThemeContext(
            brightnessOverride = WireBrightnessOverride.SYSTEM,
            fontScale = fontScale,
            textDirection = WireTextDirection.LTR,
        ),
        props = WireButtonProps(
            label = label,
            icon = icon,
            iconPosition = WireButtonIconPosition.LEADING,
            variant = WireButtonVariant.FILLED,
            loading = loading,
            androidOptions = androidOptions,
        ),
    )
}

class NativeButtonTest {
    @Test
    fun `payload validator accepts complete Expressive config and rejects malformed inputs`() {
        val valid = makeConfig(
            label = "Pay",
            icon = WireIconToken.CHECK,
            androidOptions = WireAndroidButtonOptions(
                style = WireAndroidButtonStyle.FILLED,
                size = WireAndroidButtonSize.LARGE,
                shape = WireAndroidButtonShape.PILL,
                pressedShape = WireAndroidButtonShape.SQUARE,
                motionScheme = WireAndroidMotionScheme.EXPRESSIVE,
                elevation = WireAndroidButtonElevation(defaultElevation = 2.0, pressedElevation = 6.0),
                border = WireAndroidBorderStroke(width = 1.5, colorArgb = 0xFF007AFFL),
                contentPadding = WireEdgeInsets(start = 24.0, top = 12.0, end = 24.0, bottom = 12.0),
            ),
        )
        assertTrue(ProtocolSpec.validateViewConfig(valid) is ValidationOutcome.Valid)

        val wrongProto = ProtocolSpec.validateViewConfig(makeConfig(protocolMajor = 99L))
        assertTrue(wrongProto is ValidationOutcome.Invalid)
        assertEquals(WireDiagnosticCode.UNSUPPORTED_PROTOCOL, (wrongProto as ValidationOutcome.Invalid).code)

        val blankId = ProtocolSpec.validateViewConfig(makeConfig(viewId = "  "))
        assertEquals(WireDiagnosticCode.INVALID_PAYLOAD, (blankId as ValidationOutcome.Invalid).code)

        val missingContent = ProtocolSpec.validateViewConfig(makeConfig(label = null, icon = null))
        assertEquals(WireDiagnosticCode.INVALID_PAYLOAD, (missingContent as ValidationOutcome.Invalid).code)

        val negativeElevation = ProtocolSpec.validateViewConfig(
            makeConfig(
                androidOptions = WireAndroidButtonOptions(
                    elevation = WireAndroidButtonElevation(defaultElevation = -1.0),
                ),
            ),
        )
        assertEquals(WireDiagnosticCode.INVALID_PAYLOAD, (negativeElevation as ValidationOutcome.Invalid).code)

        val invalidBorder = ProtocolSpec.validateViewConfig(
            makeConfig(
                androidOptions = WireAndroidButtonOptions(
                    border = WireAndroidBorderStroke(width = -0.5, colorArgb = 0xFF000000L),
                ),
            ),
        )
        assertEquals(WireDiagnosticCode.INVALID_PAYLOAD, (invalidBorder as ValidationOutcome.Invalid).code)
    }

    @Test
    fun `registry enforces per-engine isolation, monotonic revisions, press guards, and size deduplication`() {
        val sinkA = RecordingEventSink()
        val sinkB = RecordingEventSink()
        val registryA = NativeViewRegistry(engineId = 1L, eventSink = sinkA)
        val registryB = NativeViewRegistry(engineId = 2L, eventSink = sinkB)

        assertTrue(registryA.createOrUpdateView(makeConfig(viewId = "btn_shared", revision = 1L)).accepted)
        assertTrue(registryB.createOrUpdateView(makeConfig(viewId = "btn_shared", revision = 1L)).accepted)
        assertEquals(1, registryA.activeViewCount())
        assertEquals(1, registryB.activeViewCount())
        assertNotSame(registryA.getOrCreate("btn_shared"), registryB.getOrCreate("btn_shared"))

        // Reject stale revision on same generation
        val staleRev = registryA.createOrUpdateView(makeConfig(viewId = "btn_shared", revision = 1L))
        assertFalse(staleRev.accepted)
        assertEquals(WireDiagnosticCode.STALE_VIEW_OR_EVENT, staleRev.errorCode)

        // Newer generation resets measurement cache & advances cleanly
        assertTrue(
            registryA.createOrUpdateView(
                makeConfig(viewId = "btn_shared", generation = 2L, revision = 1L, actionId = "act_2_1"),
            ).accepted,
        )

        val stateA = registryA.getOrCreate("btn_shared")
        stateA.emitPressed()
        assertEquals(1, sinkA.events.size)
        assertEquals("act_2_1", sinkA.events.single().actionId)
        assertTrue(sinkA.events.single().payload is WirePressedEvent)
        assertEquals(0, sinkB.events.size)

        // Loading / disabled suppresses emitted taps
        assertTrue(
            registryA.createOrUpdateView(
                makeConfig(viewId = "btn_shared", generation = 2L, revision = 2L, loading = true),
            ).accepted,
        )
        stateA.emitPressed()
        assertEquals(1, sinkA.events.size)

        // Intrinsic size deduplication (<0.5dp ignored) & >=0.5dp emitted
        stateA.reportMeasuredSize(140.0, 48.0)
        stateA.reportMeasuredSize(140.3, 48.2)
        assertEquals(1, sinkA.sizes.size)
        stateA.reportMeasuredSize(142.0, 48.0)
        assertEquals(2, sinkA.sizes.size)

        // Constraint updates preserve latest revision cleanly
        registryA.updateConstraints("btn_shared", generation = 2L, revision = 3L, maxWidth = 320.0, maxHeight = null)
        assertEquals(320.0, stateA.constraintMaxWidthDp)
        assertEquals(3L, stateA.constraintRevision)

        // Disposal prevents future events or updates
        registryA.disposeView("btn_shared")
        assertTrue(stateA.disposed)
        assertEquals(0, registryA.activeViewCount())
        val afterDispose = registryA.createOrUpdateView(makeConfig(viewId = "btn_shared", generation = 2L, revision = 4L))
        assertTrue(afterDispose.accepted) // recreating a new logical ID cleanly allocates a fresh state

        registryA.disposeAll()
        val afterRegistryDispose = registryA.createOrUpdateView(makeConfig(viewId = "btn_new"))
        assertFalse(afterRegistryDispose.accepted)
        assertEquals(WireDiagnosticCode.LIFECYCLE_MISUSE, afterRegistryDispose.errorCode)
    }
}

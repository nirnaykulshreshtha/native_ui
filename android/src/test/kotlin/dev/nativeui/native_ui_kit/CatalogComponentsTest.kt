package dev.nativeui.native_ui_kit

import dev.nativeui.native_ui_kit.bridge.WireComponentProps
import dev.nativeui.native_ui_kit.bridge.WireDestinationsKind
import dev.nativeui.native_ui_kit.bridge.WireDestinationsProps
import dev.nativeui.native_ui_kit.bridge.WireIconToken
import dev.nativeui.native_ui_kit.bridge.WireItem
import dev.nativeui.native_ui_kit.bridge.WireItemPressedEvent
import dev.nativeui.native_ui_kit.bridge.WireItemToggledEvent
import dev.nativeui.native_ui_kit.bridge.WireListAccessory
import dev.nativeui.native_ui_kit.bridge.WireListRow
import dev.nativeui.native_ui_kit.bridge.WireListSectionProps
import dev.nativeui.native_ui_kit.bridge.WireSurfaceProps
import dev.nativeui.native_ui_kit.bridge.WireSurfaceStyle
import dev.nativeui.native_ui_kit.renderer.ProtocolSpec
import dev.nativeui.native_ui_kit.renderer.ValidationOutcome
import dev.nativeui.native_ui_kit.state.NativeViewRegistry
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class CatalogComponentsTest {
    private val item = WireItem(
        icon = WireIconToken.HOME,
        label = "Home",
        enabled = true,
        prominent = false,
        destructive = false,
        isSearch = false,
    )

    private fun destinations(selected: Long, items: List<WireItem> = listOf(item, item)) =
        WireDestinationsProps(
            kind = WireDestinationsKind.BOTTOM_BAR,
            items = items,
            selectedIndex = selected,
            bottomInset = 0.0,
            scrollable = false,
            showLabels = true,
        )

    private fun list(value: Boolean) = WireListSectionProps(
        rows = listOf(
            WireListRow(
                title = "Wi-Fi",
                accessory = WireListAccessory.TOGGLE,
                value = value,
                enabled = true,
                tappable = false,
                destructive = false,
            ),
        ),
        inset = true,
    )

    private fun config(props: WireComponentProps, revision: Long = 1L, acked: Long = 0L) =
        makeConfig(viewId = "view", revision = revision).copy(props = props, ackedEventSequence = acked)

    private fun isValid(props: WireComponentProps) =
        ProtocolSpec.validateViewConfig(config(props)) is ValidationOutcome.Valid

    @Test
    fun `catalog payloads are validated`() {
        assertTrue(isValid(destinations(1L)))
        assertFalse(isValid(destinations(2L)))
        assertFalse(isValid(destinations(0L, listOf(item.copy(icon = null, label = null), item))))
        assertFalse(isValid(WireSurfaceProps(style = WireSurfaceStyle.FILLED, cornerRadius = -1.0)))
        assertTrue(isValid(list(false)))
    }

    @Test
    fun `optimistic values wait for the reply from Dart`() {
        val sink = RecordingEventSink()
        val registry = NativeViewRegistry(engineId = 1L, eventSink = sink)
        val state = registry.getOrCreate("view")
        fun value() = (state.config?.props as WireListSectionProps).rows[0].value

        assertTrue(registry.createOrUpdateView(config(list(false))).accepted)
        state.toggleRow(0, true)
        assertTrue(value())
        assertTrue((sink.events.last().payload as WireItemToggledEvent).value)

        // Built before Dart saw the toggle: keep the user's choice.
        registry.createOrUpdateView(config(list(false), revision = 2L, acked = 0L))
        assertTrue(value())
        // Dart saw it and declined.
        registry.createOrUpdateView(config(list(false), revision = 3L, acked = 1L))
        assertFalse(value())
    }

    @Test
    fun `selecting a destination shows it at once and reports the index`() {
        val sink = RecordingEventSink()
        val registry = NativeViewRegistry(engineId = 1L, eventSink = sink)
        val state = registry.getOrCreate("view")
        registry.createOrUpdateView(config(destinations(0L)))
        state.selectDestination(1)
        assertEquals(1L, (state.config?.props as WireDestinationsProps).selectedIndex)
        assertEquals(1L, (sink.events.single().payload as WireItemPressedEvent).index)
    }
}

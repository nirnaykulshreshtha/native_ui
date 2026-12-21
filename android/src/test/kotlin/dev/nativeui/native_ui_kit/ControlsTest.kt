package dev.nativeui.native_ui_kit

import dev.nativeui.native_ui_kit.bridge.*
import dev.nativeui.native_ui_kit.components.limitText
import dev.nativeui.native_ui_kit.renderer.ProtocolSpec
import dev.nativeui.native_ui_kit.renderer.ValidationOutcome
import dev.nativeui.native_ui_kit.renderer.imageValid
import dev.nativeui.native_ui_kit.state.NativeViewRegistry
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class ControlsTest {
    private val item = WireItem(
        label = "One", enabled = true, prominent = false, destructive = false, isSearch = false,
    )
    private val slider = WireSliderProps(start = 2.0, min = 0.0, max = 10.0, steps = 0L)
    private val picker = WirePickerProps(
        kind = WirePickerKind.entries.first(), options = listOf(item, item), selectedIndex = 0L,
    )
    private val field = WireTextFieldProps(
        kind = WireTextFieldKind.entries.first(),
        style = WireTextFieldStyle.entries.first(),
        text = "a",
        secure = false,
        readOnly = false,
        autocorrect = true,
        keyboardType = WireKeyboardType.entries.first(),
        inputAction = WireInputAction.entries.first(),
        capitalization = WireCapitalization.entries.first(),
        minLines = 1L,
        maxLines = 1L,
        focused = false,
    )
    private val dates = WireDateProps(
        kind = WireDateKind.RANGE,
        display = WireDateDisplay.entries.first(),
        startMs = 10L,
        endMs = 20L,
        minMs = 0L,
        maxMs = 100L,
        use24Hour = false,
    )

    private val sink = RecordingEventSink()
    private val registry = NativeViewRegistry(engineId = 1L, eventSink = sink)
    private val state = registry.getOrCreate("view")

    private fun config(props: WireComponentProps, revision: Long = 1L, acked: Long = 0L) =
        makeConfig(viewId = "view", revision = revision).copy(props = props, ackedEventSequence = acked)

    private fun isValid(props: WireComponentProps) =
        ProtocolSpec.validateViewConfig(config(props)) is ValidationOutcome.Valid

    private inline fun <reified T : WireComponentProps> shown(): T = state.config?.props as T

    @Test
    fun `impossible control values are rejected`() {
        assertTrue(isValid(slider))
        assertFalse(isValid(slider.copy(min = 10.0)))
        assertFalse(isValid(slider.copy(start = 11.0)))
        assertFalse(isValid(slider.copy(start = Double.NaN)))
        assertFalse(isValid(slider.copy(end = 1.0)))
        assertTrue(isValid(picker.copy(selectedIndex = -1L)))
        assertFalse(isValid(picker.copy(selectedIndex = 2L)))
        assertTrue(isValid(field))
        assertFalse(isValid(field.copy(minLines = 4L, maxLines = 2L)))
        assertFalse(isValid(field.copy(maxLength = 0L)))
        assertTrue(isValid(dates))
        assertFalse(isValid(dates.copy(startMs = 30L)))
    }

    @Test
    fun `pictures come only from allowed places`() {
        fun path(kind: WireImageKind, path: String?) = imageValid(WireImageSource(kind = kind, path = path))
        assertTrue(path(WireImageKind.NETWORK, "https://example.com/a.png"))
        assertFalse(path(WireImageKind.NETWORK, "file:///etc/hosts"))
        assertFalse(path(WireImageKind.NETWORK, "javascript:alert(1)"))
        assertTrue(path(WireImageKind.ASSET, "assets/a.png"))
        assertFalse(path(WireImageKind.ASSET, "assets/../../secret"))
        assertFalse(path(WireImageKind.ASSET, "/assets/a.png"))
        assertTrue(path(WireImageKind.FILE, "/data/a.png"))
        assertFalse(path(WireImageKind.FILE, "/data/../a.png"))
        assertFalse(path(WireImageKind.FILE, null))
        fun memory(size: Int) = imageValid(WireImageSource(kind = WireImageKind.MEMORY, bytes = ByteArray(size)))
        assertFalse(memory(0))
        assertTrue(memory(ProtocolSpec.MAX_IMAGE_BYTES))
        assertFalse(memory(ProtocolSpec.MAX_IMAGE_BYTES + 1))
    }

    @Test
    fun `typed text survives an older reply and follows a newer one`() {
        registry.createOrUpdateView(config(field))
        state.setText("ab")
        state.setText("abc")
        registry.createOrUpdateView(config(field.copy(text = "ab"), revision = 2L, acked = 1L))
        assertEquals("abc", shown<WireTextFieldProps>().text)
        registry.createOrUpdateView(config(field.copy(text = ""), revision = 3L, acked = 2L))
        assertEquals("", shown<WireTextFieldProps>().text)
    }

    @Test
    fun `focus is reported once per change`() {
        registry.createOrUpdateView(config(field))
        state.setFocused(true)
        state.setFocused(true)
        assertEquals(listOf<Any?>(WireFocusEvent(true)), sink.events.map { it.payload })
    }

    @Test
    fun `a drag ends with its last value`() {
        registry.createOrUpdateView(config(slider))
        state.setRange(WireChangePhase.START, 2.0, null)
        state.setRange(WireChangePhase.CHANGE, 7.0, null)
        state.setRange(WireChangePhase.END, 2.0, null)
        val last = sink.events.last().payload as WireRangeEvent
        assertEquals(WireChangePhase.END, last.phase)
        assertEquals(7.0, last.start)
        assertEquals(7.0, shown<WireSliderProps>().start)
    }

    @Test
    fun `choosing updates the control at once`() {
        registry.createOrUpdateView(config(picker))
        state.selectOption(1)
        assertEquals(1L, shown<WirePickerProps>().selectedIndex)
        assertEquals(WireItemPressedEvent(1L), sink.events.single().payload)

        registry.createOrUpdateView(config(dates, revision = 2L, acked = 1L))
        state.setDates(30L, 40L)
        assertEquals(30L, shown<WireDateProps>().startMs)
        assertEquals(40L, shown<WireDateProps>().endMs)
    }

    @Test
    fun `the length limit counts whole characters`() {
        assertEquals("abc", limitText("abc", 3))
        assertEquals("ab", limitText("abc", 2))
        assertEquals("a\uD83D\uDE00", limitText("a\uD83D\uDE00b", 2))
    }
}

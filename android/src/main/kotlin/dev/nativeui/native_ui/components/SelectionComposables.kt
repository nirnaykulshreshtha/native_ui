package dev.nativeui.native_ui.components

import androidx.compose.foundation.gestures.snapping.rememberSnapFlingBehavior
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.selection.triStateToggleable
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import dev.nativeui.native_ui.bridge.*
import dev.nativeui.native_ui.state.NativeViewState

/** Accessibility label and test tag every control shares. */
internal fun Modifier.shared(config: WireViewConfig): Modifier {
    var result = this
    config.testId?.let { result = result.testTag(it) }
    config.semanticLabel?.let { label -> result = result.semantics { contentDescription = label } }
    return result
}

@Composable
internal fun TokenIcon(icon: WireIconToken?, modifier: Modifier = Modifier, description: String? = null) {
    if (icon != null) Icon(icon.toImageVector(), contentDescription = description, modifier = modifier)
}

private fun slotIcon(icon: WireIconToken?): (@Composable () -> Unit)? =
    icon?.let { { TokenIcon(it, Modifier.size(18.dp)) } }

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeToggleContent(config: WireViewConfig, props: WireToggleProps, onChange: (Boolean?) -> Unit) {
    val tint = props.tintArgb?.toComposeColor()
    when (props.kind) {
        WireToggleKind.TOGGLE -> Switch(
            checked = props.value ?: false,
            onCheckedChange = onChange,
            enabled = config.enabled,
            modifier = Modifier.shared(config),
            thumbContent = props.icon?.takeIf { props.value == true }?.let {
                { TokenIcon(it, Modifier.size(SwitchDefaults.IconSize)) }
            },
            colors = tint?.let { SwitchDefaults.colors(checkedTrackColor = it) } ?: SwitchDefaults.colors(),
        )
        WireToggleKind.BUTTON -> ToggleButton(
            checked = props.value ?: false,
            onCheckedChange = onChange,
            enabled = config.enabled,
            modifier = Modifier.shared(config),
            colors = tint?.let { ToggleButtonDefaults.colors(checkedContainerColor = it) }
                ?: ToggleButtonDefaults.colors(),
        ) {
            props.icon?.let {
                TokenIcon(it, Modifier.size(ToggleButtonDefaults.IconSize))
                Spacer(Modifier.size(ToggleButtonDefaults.IconSpacing))
            }
            Text(props.label.orEmpty())
        }
        WireToggleKind.CHECKBOX -> {
            val state = when (props.value) {
                true -> ToggleableState.On
                false -> ToggleableState.Off
                null -> ToggleableState.Indeterminate
            }
            // Unchecked, checked, then mixed for three-state boxes.
            val next = when (props.value) {
                false -> true
                true -> if (props.tristate) null else false
                null -> false
            }
            Row(
                verticalAlignment = Alignment.CenterVertically,
                modifier = Modifier
                    .shared(config)
                    .triStateToggleable(state, enabled = config.enabled, role = Role.Checkbox) { onChange(next) }
                    .defaultMinSize(48.dp, 48.dp),
            ) {
                Box(Modifier.size(48.dp), contentAlignment = Alignment.Center) {
                    TriStateCheckbox(
                        state = state,
                        onClick = null,
                        enabled = config.enabled,
                        colors = tint?.let { CheckboxDefaults.colors(checkedColor = it) } ?: CheckboxDefaults.colors(),
                    )
                }
                props.label?.let {
                    Text(
                        it,
                        color = MaterialTheme.colorScheme.onSurface,
                        modifier = Modifier.padding(end = 12.dp).alpha(if (config.enabled) 1f else 0.38f),
                    )
                }
            }
        }
    }
}

@Composable
internal fun NativeChipContent(config: WireViewConfig, props: WireChipProps, onPress: (Int) -> Unit) {
    val label: @Composable () -> Unit = { Text(props.label, maxLines = 1, overflow = TextOverflow.Ellipsis) }
    val modifier = Modifier.shared(config)
    val tint = props.tintArgb?.toComposeColor()
    val onClick = { onPress(0) }
    when (props.kind) {
        WireChipKind.ASSIST -> if (props.elevated) {
            ElevatedAssistChip(onClick, label, modifier, config.enabled, slotIcon(props.icon))
        } else {
            AssistChip(
                onClick, label, modifier, config.enabled, slotIcon(props.icon),
                colors = tint?.let { AssistChipDefaults.assistChipColors(leadingIconContentColor = it, labelColor = it) }
                    ?: AssistChipDefaults.assistChipColors(),
            )
        }
        WireChipKind.SUGGESTION -> if (props.elevated) {
            ElevatedSuggestionChip(onClick, label, modifier, config.enabled, slotIcon(props.icon))
        } else {
            SuggestionChip(onClick, label, modifier, config.enabled, slotIcon(props.icon))
        }
        WireChipKind.FILTER -> {
            val leading = slotIcon(if (props.selected) WireIconToken.CHECK else props.icon)
            val colors = tint?.let { FilterChipDefaults.filterChipColors(selectedContainerColor = it) }
                ?: FilterChipDefaults.filterChipColors()
            if (props.elevated) {
                ElevatedFilterChip(props.selected, onClick, label, modifier, config.enabled, leading)
            } else {
                FilterChip(props.selected, onClick, label, modifier, config.enabled, leading, colors = colors)
            }
        }
        WireChipKind.INPUT -> InputChip(
            selected = props.selected,
            onClick = onClick,
            label = label,
            modifier = modifier,
            enabled = config.enabled,
            leadingIcon = slotIcon(props.icon),
            trailingIcon = if (!props.removable) null else {
                {
                    val remove = androidx.compose.ui.res.stringResource(android.R.string.cancel)
                    Box(
                        Modifier
                            .size(24.dp)
                            .selectable(false, enabled = config.enabled, role = Role.Button) { onPress(-1) },
                        contentAlignment = Alignment.Center,
                    ) { TokenIcon(WireIconToken.CLOSE, Modifier.size(18.dp), "$remove ${props.label}") }
                }
            },
        )
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun NativeSliderContent(
    config: WireViewConfig,
    props: WireSliderProps,
    onChange: (WireChangePhase, Double, Double?) -> Unit,
) {
    val tint = props.tintArgb?.toComposeColor()
    val colors = tint?.let { SliderDefaults.colors(thumbColor = it, activeTrackColor = it) } ?: SliderDefaults.colors()
    val range = props.min.toFloat()..props.max.toFloat()
    val steps = (props.steps.toInt() - 1).coerceAtLeast(0)
    var dragging by remember { mutableStateOf(false) }
    val latest by rememberUpdatedState(props)
    fun change(start: Double, end: Double?) {
        if (!dragging) {
            dragging = true
            onChange(WireChangePhase.START, latest.start, latest.end)
        }
        onChange(WireChangePhase.CHANGE, start, end)
    }
    val finished = {
        dragging = false
        onChange(WireChangePhase.END, latest.start, latest.end)
    }
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        TokenIcon(props.minIcon)
        val modifier = Modifier.weight(1f).shared(config)
        val end = props.end
        if (end == null) {
            Slider(
                value = props.start.toFloat(),
                onValueChange = { change(it.toDouble(), null) },
                modifier = modifier,
                enabled = config.enabled,
                valueRange = range,
                steps = steps,
                onValueChangeFinished = finished,
                colors = colors,
            )
        } else {
            RangeSlider(
                value = props.start.toFloat()..end.toFloat(),
                onValueChange = { change(it.start.toDouble(), it.endInclusive.toDouble()) },
                modifier = modifier,
                enabled = config.enabled,
                valueRange = range,
                steps = steps,
                onValueChangeFinished = finished,
                colors = colors,
            )
        }
        TokenIcon(props.maxIcon)
    }
}

@Composable
internal fun NativeStepperContent(config: WireViewConfig, props: WireStepperProps, onChange: (Double) -> Unit) {
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.shared(config)) {
        props.label?.let {
            Text(it, Modifier.weight(1f), color = MaterialTheme.colorScheme.onSurface)
        }
        FilledTonalIconButton(
            onClick = { onChange((props.value - props.step).coerceAtLeast(props.min)) },
            enabled = config.enabled && props.value > props.min,
            modifier = Modifier.semantics { contentDescription = "−" },
        ) { Text("−", style = MaterialTheme.typography.titleLarge) }
        Text(
            props.valueText,
            color = MaterialTheme.colorScheme.onSurface,
            style = MaterialTheme.typography.titleMedium,
            modifier = Modifier.padding(horizontal = 12.dp),
        )
        FilledTonalIconButton(
            onClick = { onChange((props.value + props.step).coerceAtMost(props.max)) },
            enabled = config.enabled && props.value < props.max,
            modifier = Modifier.semantics { contentDescription = "+" },
        ) { Text("+", style = MaterialTheme.typography.titleLarge) }
    }
}

/** Connected buttons, shared by segmented controls and connected groups. */
@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun ConnectedButtons(
    items: List<WireItem>,
    isSelected: (Int) -> Boolean,
    enabled: Boolean,
    single: Boolean,
    modifier: Modifier = Modifier,
    itemModifier: RowScope.(Int) -> Modifier = { Modifier },
    onClick: (Int, Boolean) -> Unit,
) {
    Row(
        modifier.selectableGroup(),
        horizontalArrangement = Arrangement.spacedBy(ButtonGroupDefaults.ConnectedSpaceBetween),
    ) {
        items.forEachIndexed { index, item ->
            ToggleButton(
                checked = isSelected(index),
                onCheckedChange = { onClick(index, it) },
                enabled = enabled && item.enabled,
                modifier = itemModifier(index).semantics {
                    if (single) this[androidx.compose.ui.semantics.SemanticsProperties.Role] = Role.RadioButton
                    item.semanticLabel?.let { contentDescription = it }
                },
                contentPadding = PaddingValues(horizontal = 12.dp),
                shapes = when {
                    items.size == 1 -> ToggleButtonDefaults.shapesFor(ButtonDefaults.MinHeight)
                    index == 0 -> ButtonGroupDefaults.connectedLeadingButtonShapes()
                    index == items.lastIndex -> ButtonGroupDefaults.connectedTrailingButtonShapes()
                    else -> ButtonGroupDefaults.connectedMiddleButtonShapes()
                },
            ) {
                TokenIcon(item.icon, Modifier.size(18.dp))
                if (item.icon != null && item.label != null) Spacer(Modifier.width(6.dp))
                item.label?.let { Text(it, maxLines = 1, overflow = TextOverflow.Ellipsis) }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun NativePickerContent(config: WireViewConfig, props: WirePickerProps, onSelect: (Int) -> Unit) {
    val selected = props.selectedIndex.toInt()
    when (props.kind) {
        WirePickerKind.SEGMENTED -> ConnectedButtons(
            items = props.options,
            isSelected = { it == selected },
            enabled = config.enabled,
            single = true,
            modifier = Modifier.shared(config).fillMaxWidth(),
            itemModifier = { Modifier.weight(1f) },
            onClick = { index, _ -> onSelect(index) },
        )
        WirePickerKind.RADIO -> Column(Modifier.shared(config).selectableGroup()) {
            props.label?.let {
                Text(it, style = MaterialTheme.typography.labelLarge, color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
            props.options.forEachIndexed { index, option ->
                val enabled = config.enabled && option.enabled
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .selectable(index == selected, enabled = enabled, role = Role.RadioButton) { onSelect(index) }
                        .heightIn(min = 48.dp)
                        .alpha(if (enabled) 1f else 0.38f),
                ) {
                    RadioButton(selected = index == selected, onClick = null)
                    TokenIcon(option.icon)
                    Text(option.label.orEmpty(), color = MaterialTheme.colorScheme.onSurface)
                }
            }
        }
        WirePickerKind.MENU -> {
            var expanded by remember { mutableStateOf(false) }
            ExposedDropdownMenuBox(expanded = expanded, onExpandedChange = { expanded = config.enabled && it }) {
                OutlinedTextField(
                    value = props.options.getOrNull(selected)?.label.orEmpty(),
                    onValueChange = {},
                    readOnly = true,
                    singleLine = true,
                    enabled = config.enabled,
                    label = props.label?.let { { Text(it) } },
                    leadingIcon = props.options.getOrNull(selected)?.icon?.let { { TokenIcon(it) } },
                    trailingIcon = { ExposedDropdownMenuDefaults.TrailingIcon(expanded) },
                    modifier = Modifier
                        .shared(config)
                        .let { if (config.fillWidth) it.fillMaxWidth() else it }
                        .menuAnchor(ExposedDropdownMenuAnchorType.PrimaryNotEditable, config.enabled),
                )
                ExposedDropdownMenu(expanded = expanded, onDismissRequest = { expanded = false }) {
                    props.options.forEachIndexed { index, option ->
                        DropdownMenuItem(
                            text = { Text(option.label.orEmpty()) },
                            leadingIcon = option.icon?.let { { TokenIcon(it) } },
                            trailingIcon = if (index == selected) {
                                { TokenIcon(WireIconToken.CHECK) }
                            } else {
                                null
                            },
                            enabled = option.enabled,
                            onClick = {
                                expanded = false
                                onSelect(index)
                            },
                        )
                    }
                }
            }
        }
        WirePickerKind.WHEEL -> WheelPicker(config, props, selected, onSelect)
    }
}

private val wheelRow = 40.dp

/** Android has no wheel picker, so this is a list that snaps to its middle row. */
@Composable
private fun WheelPicker(config: WireViewConfig, props: WirePickerProps, selected: Int, onSelect: (Int) -> Unit) {
    val state = rememberLazyListState(initialFirstVisibleItemIndex = selected.coerceAtLeast(0))
    val latest by rememberUpdatedState(selected)
    LaunchedEffect(selected) {
        if (selected >= 0 && !state.isScrollInProgress && state.firstVisibleItemIndex != selected) {
            state.animateScrollToItem(selected)
        }
    }
    LaunchedEffect(state) {
        var moved = false
        snapshotFlow { state.isScrollInProgress }.collect { scrolling ->
            if (scrolling) {
                moved = true
            } else if (moved) {
                moved = false
                if (state.firstVisibleItemIndex != latest) onSelect(state.firstVisibleItemIndex)
            }
        }
    }
    Box(Modifier.shared(config).fillMaxWidth().height(wheelRow * 5), contentAlignment = Alignment.Center) {
        Surface(
            color = MaterialTheme.colorScheme.secondaryContainer,
            shape = MaterialTheme.shapes.medium,
            modifier = Modifier.fillMaxWidth().height(wheelRow),
            content = {},
        )
        LazyColumn(
            state = state,
            userScrollEnabled = config.enabled,
            flingBehavior = rememberSnapFlingBehavior(state),
            contentPadding = PaddingValues(vertical = wheelRow * 2),
            modifier = Modifier.fillMaxSize().selectableGroup(),
        ) {
            items(props.options.size) { index ->
                val distance = kotlin.math.abs(index - state.firstVisibleItemIndex)
                Box(
                    contentAlignment = Alignment.Center,
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(wheelRow)
                        .selectable(index == selected, enabled = config.enabled, role = Role.RadioButton) {
                            onSelect(index)
                        }
                        .alpha((1f - distance * 0.28f).coerceAtLeast(0.3f)),
                ) {
                    Text(props.options[index].label.orEmpty(), color = MaterialTheme.colorScheme.onSurface)
                }
            }
        }
    }
}

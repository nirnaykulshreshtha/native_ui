package dev.nativeui.native_ui_kit.components

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.layout
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import dev.nativeui.native_ui_kit.bridge.*

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeIconButtonContent(
    config: WireViewConfig,
    props: WireIconButtonProps,
    onPress: () -> Unit,
    onToggle: (Boolean) -> Unit,
) {
    val tint = props.tintArgb?.toComposeColor() ?: Color.Unspecified
    val (container, iconSize) = when (props.size) {
        WireAndroidButtonSize.EXTRA_SMALL ->
            IconButtonDefaults.extraSmallContainerSize() to IconButtonDefaults.extraSmallIconSize
        WireAndroidButtonSize.SMALL -> IconButtonDefaults.smallContainerSize() to IconButtonDefaults.smallIconSize
        WireAndroidButtonSize.MEDIUM -> IconButtonDefaults.mediumContainerSize() to IconButtonDefaults.mediumIconSize
        WireAndroidButtonSize.LARGE -> IconButtonDefaults.largeContainerSize() to IconButtonDefaults.largeIconSize
        WireAndroidButtonSize.EXTRA_LARGE ->
            IconButtonDefaults.extraLargeContainerSize() to IconButtonDefaults.extraLargeIconSize
    }
    val modifier = Modifier.shared(config).size(container)
    val selected = props.selected
    val content: @Composable () -> Unit = {
        TokenIcon(if (selected == true) props.selectedIcon ?: props.icon else props.icon, Modifier.size(iconSize))
    }
    // Android has no glass, so glass styles use the closest Material ones.
    val style = when (props.style) {
        WireIconButtonStyle.GLASS -> WireIconButtonStyle.TONAL
        WireIconButtonStyle.GLASS_PROMINENT -> WireIconButtonStyle.FILLED
        else -> props.style
    }
    val enabled = config.enabled
    if (selected != null) {
        val shapes = IconButtonDefaults.toggleableShapes()
        when (style) {
            WireIconButtonStyle.FILLED -> FilledIconToggleButton(
                selected, onToggle, shapes, modifier, enabled,
                IconButtonDefaults.filledIconToggleButtonColors(checkedContainerColor = tint), content = content,
            )
            WireIconButtonStyle.TONAL -> FilledTonalIconToggleButton(
                selected, onToggle, shapes, modifier, enabled,
                IconButtonDefaults.filledTonalIconToggleButtonColors(checkedContainerColor = tint), content = content,
            )
            WireIconButtonStyle.OUTLINED ->
                OutlinedIconToggleButton(selected, onToggle, shapes, modifier, enabled, content = content)
            else -> IconToggleButton(
                selected, onToggle, shapes, modifier, enabled,
                IconButtonDefaults.iconToggleButtonColors(checkedContentColor = tint), content = content,
            )
        }
        return
    }
    val button: @Composable () -> Unit = {
        val shapes = IconButtonDefaults.shapes()
        when (style) {
            WireIconButtonStyle.FILLED -> FilledIconButton(
                onPress, shapes, modifier, enabled,
                IconButtonDefaults.filledIconButtonColors(containerColor = tint), content = content,
            )
            WireIconButtonStyle.TONAL -> FilledTonalIconButton(
                onPress, shapes, modifier, enabled,
                IconButtonDefaults.filledTonalIconButtonColors(containerColor = tint), content = content,
            )
            WireIconButtonStyle.OUTLINED ->
                OutlinedIconButton(onPress, shapes, modifier, enabled, content = content)
            else -> IconButton(
                onPress, shapes, modifier, enabled,
                IconButtonDefaults.iconButtonColors(contentColor = tint), content = content,
            )
        }
    }
    val badge = props.badge
    if (badge == null) {
        button()
    } else {
        BadgedBox(badge = { if (badge.isEmpty()) Badge() else Badge { Text(badge) } }) { button() }
    }
}

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeButtonGroupContent(
    config: WireViewConfig,
    props: WireButtonGroupProps,
    onPress: (Int) -> Unit,
    onToggle: (Int, Boolean) -> Unit,
) {
    val multiple = props.selection == WireGroupSelection.MULTIPLE
    val isSelected = { index: Int ->
        props.selection != WireGroupSelection.NONE && index.toLong() in props.selected
    }
    val click = { index: Int, value: Boolean -> if (multiple) onToggle(index, value) else onPress(index) }
    val height = when (props.size) {
        WireAndroidButtonSize.EXTRA_SMALL -> ButtonDefaults.ExtraSmallContainerHeight
        WireAndroidButtonSize.SMALL -> ButtonDefaults.MinHeight
        WireAndroidButtonSize.MEDIUM -> ButtonDefaults.MediumContainerHeight
        WireAndroidButtonSize.LARGE -> ButtonDefaults.LargeContainerHeight
        WireAndroidButtonSize.EXTRA_LARGE -> ButtonDefaults.ExtraLargeContainerHeight
    }
    if (props.connected) {
        ConnectedButtons(
            items = props.items,
            isSelected = isSelected,
            enabled = config.enabled,
            single = props.selection == WireGroupSelection.SINGLE,
            modifier = Modifier.shared(config),
            itemModifier = { Modifier.heightIn(min = height) },
            onClick = click,
        )
        return
    }
    // Pressing one button widens it and squeezes its neighbours.
    ButtonGroup(
        overflowIndicator = { ButtonGroupDefaults.OverflowIndicator(it) },
        modifier = Modifier.shared(config).heightIn(min = height),
    ) {
        props.items.forEachIndexed { index, item ->
            val icon: (@Composable () -> Unit)? = item.icon?.let {
                { TokenIcon(it, Modifier.size(20.dp), item.semanticLabel.takeIf { item.label == null }) }
            }
            if (props.selection == WireGroupSelection.NONE) {
                clickableItem(
                    onClick = { onPress(index) },
                    label = item.label.orEmpty(),
                    icon = icon,
                    enabled = config.enabled && item.enabled,
                )
            } else {
                toggleableItem(
                    checked = isSelected(index),
                    label = item.label.orEmpty(),
                    onCheckedChange = { click(index, it) },
                    icon = icon,
                    enabled = config.enabled && item.enabled,
                )
            }
        }
    }
}

@Composable
internal fun MenuEntries(items: List<WireMenuItem>, onSelect: (Int) -> Unit) {
    items.forEachIndexed { index, item ->
        if (item.dividerBefore) HorizontalDivider(Modifier.padding(vertical = 4.dp))
        val color = if (item.destructive) MaterialTheme.colorScheme.error else Color.Unspecified
        DropdownMenuItem(
            text = {
                Column {
                    Text(item.title)
                    item.subtitle?.let { Text(it, style = MaterialTheme.typography.bodySmall) }
                }
            },
            onClick = { onSelect(index) },
            leadingIcon = item.icon?.let { { TokenIcon(it) } },
            trailingIcon = if (item.checked) ({ TokenIcon(WireIconToken.CHECK) }) else null,
            enabled = item.enabled,
            colors = MenuDefaults.itemColors(textColor = color, leadingIconColor = color),
        )
    }
}

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeMenuContent(config: WireViewConfig, props: WireMenuProps, onSelect: (Int) -> Unit) {
    var expanded by remember { mutableStateOf(false) }
    val enabled = config.enabled
    val tint = props.tintArgb?.toComposeColor() ?: Color.Unspecified
    val title: @Composable RowScope.() -> Unit = {
        TokenIcon(props.icon, Modifier.size(ButtonDefaults.IconSize))
        if (props.icon != null && props.label != null) Spacer(Modifier.width(ButtonDefaults.IconSpacing))
        props.label?.let { Text(it) }
    }
    Box {
        if (props.kind == WireMenuKind.SPLIT) {
            val more = Modifier.semantics {
                contentDescription = props.items.joinToString { it.title }
            }
            val arrow: @Composable RowScope.() -> Unit = { TokenIcon(WireIconToken.CHEVRON_DOWN) }
            val toggle = { next: Boolean -> expanded = next }
            SplitButtonLayout(
                leadingButton = {
                    when (props.variant) {
                        WireButtonVariant.TONAL, WireButtonVariant.GLASS ->
                            SplitButtonDefaults.TonalLeadingButton({ onSelect(-1) }, enabled = enabled, content = title)
                        WireButtonVariant.OUTLINED, WireButtonVariant.TEXT ->
                            SplitButtonDefaults.OutlinedLeadingButton({ onSelect(-1) }, enabled = enabled, content = title)
                        WireButtonVariant.ELEVATED ->
                            SplitButtonDefaults.ElevatedLeadingButton({ onSelect(-1) }, enabled = enabled, content = title)
                        else -> SplitButtonDefaults.LeadingButton(
                            { onSelect(-1) },
                            enabled = enabled,
                            colors = ButtonDefaults.buttonColors(containerColor = tint),
                            content = title,
                        )
                    }
                },
                trailingButton = {
                    when (props.variant) {
                        WireButtonVariant.TONAL, WireButtonVariant.GLASS ->
                            SplitButtonDefaults.TonalTrailingButton(expanded, toggle, more, enabled, content = arrow)
                        WireButtonVariant.OUTLINED, WireButtonVariant.TEXT ->
                            SplitButtonDefaults.OutlinedTrailingButton(expanded, toggle, more, enabled, content = arrow)
                        WireButtonVariant.ELEVATED ->
                            SplitButtonDefaults.ElevatedTrailingButton(expanded, toggle, more, enabled, content = arrow)
                        else -> SplitButtonDefaults.TrailingButton(
                            expanded, toggle, more, enabled,
                            colors = ButtonDefaults.buttonColors(containerColor = tint),
                            content = arrow,
                        )
                    }
                },
                modifier = Modifier.shared(config),
            )
        } else {
            val open = { expanded = true }
            val modifier = Modifier.shared(config)
            if (props.label == null) {
                when (props.variant) {
                    WireButtonVariant.TEXT, WireButtonVariant.AUTOMATIC ->
                        IconButton(open, modifier, enabled) { TokenIcon(props.icon) }
                    else -> FilledTonalIconButton(open, modifier, enabled) { TokenIcon(props.icon) }
                }
            } else {
                when (props.variant) {
                    WireButtonVariant.FILLED, WireButtonVariant.GLASS_PROMINENT -> Button(
                        open, modifier, enabled,
                        colors = ButtonDefaults.buttonColors(containerColor = tint), content = title,
                    )
                    WireButtonVariant.ELEVATED -> ElevatedButton(open, modifier, enabled, content = title)
                    WireButtonVariant.OUTLINED -> OutlinedButton(open, modifier, enabled, content = title)
                    WireButtonVariant.TEXT -> TextButton(open, modifier, enabled, content = title)
                    else -> FilledTonalButton(open, modifier, enabled, content = title)
                }
            }
        }
        DropdownMenu(expanded = expanded, onDismissRequest = { expanded = false }) {
            MenuEntries(props.items) {
                expanded = false
                onSelect(it)
            }
        }
    }
}

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeFabContent(config: WireViewConfig, props: WireFabProps, onSelect: (Int) -> Unit) {
    val container = props.tintArgb?.toComposeColor() ?: FloatingActionButtonDefaults.containerColor
    val modifier = Modifier.shared(config)
    val press = { if (config.enabled) onSelect(-1) }
    val icon: @Composable () -> Unit = { TokenIcon(props.icon) }
    val label = props.label
    if (props.items.isNotEmpty()) {
        var expanded by remember { mutableStateOf(false) }
        androidx.activity.compose.BackHandler(expanded) { expanded = false }
        FloatingActionButtonMenu(
            expanded = expanded,
            // The component reserves a screen margin; Flutter already adds one.
            modifier = Modifier.layout { measurable, constraints ->
                val placeable = measurable.measure(constraints)
                val margin = 16.dp.roundToPx()
                layout((placeable.width - margin).coerceAtLeast(1), (placeable.height - margin).coerceAtLeast(1)) {
                    placeable.placeRelative(0, 0)
                }
            },
            button = {
                ToggleFloatingActionButton(expanded, { expanded = it }, modifier) {
                    val shown = if (checkedProgress > 0.5f) WireIconToken.CLOSE else props.icon
                    Icon(
                        shown.toImageVector(),
                        contentDescription = null,
                        modifier = with(ToggleFloatingActionButtonDefaults) { Modifier.animateIcon({ checkedProgress }) },
                    )
                }
            },
        ) {
            props.items.forEachIndexed { index, item ->
                FloatingActionButtonMenuItem(
                    onClick = {
                        expanded = false
                        if (item.enabled) onSelect(index)
                    },
                    text = { Text(item.title) },
                    icon = { TokenIcon(item.icon) },
                )
            }
        }
        return
    }
    if (label != null) {
        ExtendedFloatingActionButton(
            text = { Text(label) }, icon = icon, onClick = press, modifier = modifier,
            expanded = props.extended, containerColor = container,
        )
        return
    }
    when (props.size) {
        WireFabSize.SMALL -> SmallFloatingActionButton(press, modifier, containerColor = container, content = icon)
        WireFabSize.REGULAR -> FloatingActionButton(press, modifier, containerColor = container, content = icon)
        WireFabSize.MEDIUM -> MediumFloatingActionButton(press, modifier, containerColor = container) {
            TokenIcon(props.icon, Modifier.size(FloatingActionButtonDefaults.MediumIconSize))
        }
        WireFabSize.LARGE -> LargeFloatingActionButton(press, modifier, containerColor = container) {
            TokenIcon(props.icon, Modifier.size(FloatingActionButtonDefaults.LargeIconSize))
        }
    }
}

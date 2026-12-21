package dev.nativeui.native_ui_kit.components

import androidx.compose.animation.Crossfade
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.BottomAppBar
import androidx.compose.material3.BottomAppBarDefaults
import androidx.compose.material3.CenterAlignedTopAppBar
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ExperimentalMaterial3ExpressiveApi
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.FloatingToolbarDefaults
import androidx.compose.material3.HorizontalFloatingToolbar
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.IconButtonDefaults
import androidx.compose.material3.LargeFlexibleTopAppBar
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.MediumFlexibleTopAppBar
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarDefaults
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailDefaults
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.PrimaryScrollableTabRow
import androidx.compose.material3.PrimaryTabRow
import androidx.compose.material3.Tab
import androidx.compose.material3.TabRowDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.VerticalFloatingToolbar
import androidx.compose.material3.rememberTopAppBarState
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.Density
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.layout
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import dev.nativeui.native_ui_kit.bridge.WireAppBarProps
import dev.nativeui.native_ui_kit.bridge.WireAppBarVariant
import dev.nativeui.native_ui_kit.bridge.WireDestinationsKind
import dev.nativeui.native_ui_kit.bridge.WireDestinationsProps
import dev.nativeui.native_ui_kit.bridge.WireIconToken
import dev.nativeui.native_ui_kit.bridge.WireItem
import dev.nativeui.native_ui_kit.bridge.WireToolbarKind
import dev.nativeui.native_ui_kit.bridge.WireToolbarProps

@Composable
private fun ItemIcon(item: WireItem, icon: WireIconToken?, description: String?) {
    if (icon == null) return
    val content: @Composable () -> Unit = {
        Icon(imageVector = icon.toImageVector(), contentDescription = description)
    }
    val badge = item.badge
    if (badge == null) content() else BadgedBox(badge = { Badge { Text(badge) } }) { content() }
}

@Composable
private fun BarAction(item: WireItem, onClick: () -> Unit) {
    val description = item.semanticLabel ?: item.label
    val error = MaterialTheme.colorScheme.error
    when {
        item.icon == null -> TextButton(onClick = onClick, enabled = item.enabled) {
            Text(item.label.orEmpty(), color = if (item.destructive) error else Color.Unspecified)
        }
        item.prominent -> FilledIconButton(onClick = onClick, enabled = item.enabled) {
            ItemIcon(item, item.icon, description)
        }
        else -> IconButton(
            onClick = onClick,
            enabled = item.enabled,
            colors = IconButtonDefaults.iconButtonColors(
                contentColor = if (item.destructive) error else LocalContentColor.current,
            ),
        ) {
            ItemIcon(item, item.icon, description)
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class, ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeAppBarContent(props: WireAppBarProps, onPress: (Int) -> Unit) {
    val insets = WindowInsets(top = props.topInset.dp)
    val container = when {
        props.transparent -> Color.Transparent
        else -> props.backgroundArgb?.toComposeColor() ?: Color.Unspecified
    }
    val title: @Composable () -> Unit = {
        Crossfade(props.title, label = "title") { Text(it, maxLines = 1, overflow = TextOverflow.Ellipsis) }
    }
    // Flutter owns the scrolling, so it only tells the bar whether to collapse.
    val barState = rememberTopAppBarState()
    val tall = props.variant == WireAppBarVariant.MEDIUM || props.variant == WireAppBarVariant.LARGE
    // Flutter shrinks the view as the body scrolls; the bar collapses to fit.
    val expanded = when (props.variant) {
        WireAppBarVariant.MEDIUM -> if (props.subtitle == null) 112.dp else 136.dp
        else -> if (props.subtitle == null) 120.dp else 152.dp
    }
    var viewHeight by remember { mutableIntStateOf(0) }
    val density = LocalDensity.current
    val heightOffset = with(density) {
        if (viewHeight == 0) 0f else (viewHeight - (expanded + props.topInset.dp).toPx()).coerceAtMost(0f)
    }
    SideEffect {
        barState.contentOffset = if (props.scrolled) -1000f else 0f
        if (tall && barState.heightOffsetLimit.isFinite() && barState.heightOffsetLimit > -10_000f) {
            barState.heightOffset = heightOffset.coerceAtLeast(barState.heightOffsetLimit)
        }
    }
    val behavior = if (tall) {
        TopAppBarDefaults.exitUntilCollapsedScrollBehavior(barState, canScroll = { false })
    } else {
        TopAppBarDefaults.pinnedScrollBehavior(barState, canScroll = { false })
    }
    val subtitle: (@Composable () -> Unit)? = props.subtitle?.let {
        { Text(it, maxLines = 1, overflow = TextOverflow.Ellipsis) }
    }
    val navigation: @Composable () -> Unit = {
        props.leading?.let { BarAction(it) { onPress(-1) } }
    }
    val actions: @Composable RowScope.() -> Unit = {
        props.actions.forEachIndexed { index, item -> BarAction(item) { onPress(index) } }
    }
    val track = Modifier.layout { measurable, constraints ->
        if (tall && constraints.hasBoundedHeight) viewHeight = constraints.maxHeight
        val placeable = measurable.measure(constraints)
        layout(placeable.width, placeable.height) { placeable.placeRelative(0, 0) }
    }
    when (props.variant) {
        WireAppBarVariant.STANDARD -> {
            val colors = TopAppBarDefaults.topAppBarColors(containerColor = container, scrolledContainerColor = container)
            if (subtitle == null) {
                TopAppBar(title = title, navigationIcon = navigation, actions = actions, windowInsets = insets, colors = colors, scrollBehavior = behavior)
            } else {
                TopAppBar(title = title, subtitle = subtitle, navigationIcon = navigation, actions = actions, windowInsets = insets, colors = colors, scrollBehavior = behavior)
            }
        }
        WireAppBarVariant.CENTERED -> {
            val colors = TopAppBarDefaults.topAppBarColors(containerColor = container, scrolledContainerColor = container)
            if (subtitle == null) {
                CenterAlignedTopAppBar(title = title, navigationIcon = navigation, actions = actions, windowInsets = insets, colors = colors, scrollBehavior = behavior)
            } else {
                TopAppBar(
                    title = title,
                    subtitle = subtitle,
                    navigationIcon = navigation,
                    actions = actions,
                    titleHorizontalAlignment = androidx.compose.ui.Alignment.CenterHorizontally,
                    windowInsets = insets,
                    colors = colors,
                    scrollBehavior = behavior,
                )
            }
        }
        WireAppBarVariant.MEDIUM -> MediumFlexibleTopAppBar(
            modifier = track,
            title = title,
            subtitle = subtitle,
            navigationIcon = navigation,
            actions = actions,
            windowInsets = insets,
            colors = TopAppBarDefaults.topAppBarColors(containerColor = container, scrolledContainerColor = container),
            scrollBehavior = behavior,
        )
        WireAppBarVariant.LARGE -> LargeFlexibleTopAppBar(
            modifier = track,
            title = title,
            subtitle = subtitle,
            navigationIcon = navigation,
            actions = actions,
            windowInsets = insets,
            colors = TopAppBarDefaults.topAppBarColors(containerColor = container, scrolledContainerColor = container),
            scrollBehavior = behavior,
        )
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun NativeDestinationsContent(props: WireDestinationsProps, onSelect: (Int) -> Unit) {
    val selected = props.selectedIndex.toInt()
    val background = props.backgroundArgb?.toComposeColor()
    when (props.kind) {
        WireDestinationsKind.BOTTOM_BAR -> NavigationBar(
            containerColor = background ?: NavigationBarDefaults.containerColor,
            windowInsets = WindowInsets(bottom = props.bottomInset.dp),
        ) {
            props.items.forEachIndexed { index, item ->
                NavigationBarItem(
                    selected = index == selected,
                    onClick = { onSelect(index) },
                    enabled = item.enabled,
                    icon = { DestinationIcon(item, index == selected) },
                    label = item.label?.let { { DestinationLabel(it) } },
                    alwaysShowLabel = props.showLabels,
                )
            }
        }
        WireDestinationsKind.RAIL -> NavigationRail(
            containerColor = background ?: NavigationRailDefaults.ContainerColor,
            windowInsets = WindowInsets(0.dp),
        ) {
            props.items.forEachIndexed { index, item ->
                NavigationRailItem(
                    selected = index == selected,
                    onClick = { onSelect(index) },
                    enabled = item.enabled,
                    icon = { DestinationIcon(item, index == selected) },
                    label = item.label?.let { { DestinationLabel(it) } },
                    alwaysShowLabel = props.showLabels,
                )
            }
        }
        WireDestinationsKind.TABS -> {
            val tabs: @Composable () -> Unit = {
                props.items.forEachIndexed { index, item ->
                    Tab(
                        selected = index == selected,
                        onClick = { onSelect(index) },
                        enabled = item.enabled,
                        text = item.label?.let { { Text(it, maxLines = 1, overflow = TextOverflow.Ellipsis) } },
                        icon = item.icon?.let { { DestinationIcon(item, index == selected) } },
                    )
                }
            }
            val container = background ?: TabRowDefaults.primaryContainerColor
            if (props.scrollable) {
                PrimaryScrollableTabRow(selectedTabIndex = selected, containerColor = container, tabs = tabs)
            } else {
                PrimaryTabRow(selectedTabIndex = selected, containerColor = container, tabs = tabs)
            }
        }
    }
}

/**
 * Very large labels do not fit side by side, so their text size stops growing at
 * 130% and a long word is shortened instead of broken in the middle.
 */
@Composable
private fun DestinationLabel(text: String) {
    val density = LocalDensity.current
    CompositionLocalProvider(LocalDensity provides Density(density.density, density.fontScale.coerceAtMost(1.3f))) {
        Text(text, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

@Composable
private fun DestinationIcon(item: WireItem, selected: Boolean) {
    ItemIcon(
        item = item,
        icon = if (selected) item.selectedIcon ?: item.icon else item.icon,
        // The visible label already names the destination.
        description = item.semanticLabel,
    )
}

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeToolbarContent(props: WireToolbarProps, onPress: (Int) -> Unit) {
    if (props.kind == WireToolbarKind.DOCKED) {
        BottomAppBar(
            actions = {
                props.items.forEachIndexed { index, item -> BarAction(item) { onPress(index) } }
            },
            containerColor = BottomAppBarDefaults.containerColor,
            windowInsets = WindowInsets(bottom = props.bottomInset.dp),
        )
        return
    }
    val colors = if (props.vibrant) {
        FloatingToolbarDefaults.vibrantFloatingToolbarColors()
    } else {
        FloatingToolbarDefaults.standardFloatingToolbarColors()
    }
    if (props.vertical) {
        VerticalFloatingToolbar(expanded = true, colors = colors) {
            props.items.forEachIndexed { index, item -> BarAction(item) { onPress(index) } }
        }
    } else {
        HorizontalFloatingToolbar(expanded = true, colors = colors) {
            props.items.forEachIndexed { index, item -> BarAction(item) { onPress(index) } }
        }
    }
}

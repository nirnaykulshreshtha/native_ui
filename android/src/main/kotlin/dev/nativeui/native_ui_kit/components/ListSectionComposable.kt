package dev.nativeui.native_ui_kit.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.ExperimentalMaterial3ExpressiveApi
import androidx.compose.material3.Icon
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.RadioButton
import androidx.compose.material3.SegmentedListItem
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import dev.nativeui.native_ui_kit.bridge.WireListAccessory
import dev.nativeui.native_ui_kit.bridge.WireListRow
import dev.nativeui.native_ui_kit.bridge.WireListSectionProps

@Composable
internal fun NativeListSectionContent(
    props: WireListSectionProps,
    onPress: (Int) -> Unit,
    onToggle: (Int, Boolean) -> Unit,
) {
    Column(Modifier.fillMaxWidth().padding(horizontal = if (props.inset) 16.dp else 0.dp)) {
        props.header?.let {
            Text(
                text = it,
                style = MaterialTheme.typography.titleSmall,
                color = MaterialTheme.colorScheme.primary,
                modifier = Modifier
                    .padding(start = 16.dp, end = 16.dp, top = 16.dp, bottom = 8.dp)
                    .semantics { heading() },
            )
        }
        val choices = props.rows.any { it.accessory == WireListAccessory.CHECKMARK }
        Column(
            modifier = if (choices) Modifier.selectableGroup() else Modifier,
            verticalArrangement = Arrangement.spacedBy(if (props.inset) ListItemDefaults.SegmentedGap else 0.dp),
        ) {
            props.rows.forEachIndexed { index, row ->
                if (props.inset) {
                    SegmentedRow(row, index, props.rows.size, { onPress(index) }) { onToggle(index, it) }
                } else {
                    PlainRow(row, { onPress(index) }) { onToggle(index, it) }
                }
            }
        }
        props.footer?.let {
            Text(
                text = it,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp),
            )
        }
    }
}

/** A radio button leads a choice row, unless the row's own icon is already there. */
private fun leadingSlot(row: WireListRow): (@Composable () -> Unit)? {
    val icon = row.icon
    return when {
        icon != null -> ({ Icon(icon.toImageVector(), contentDescription = null) })
        row.accessory == WireListAccessory.CHECKMARK -> ({ RadioButton(row.value, null, enabled = row.enabled) })
        else -> null
    }
}

/**
 * Values, switches, and radio buttons. A disclosure row has no chevron, because
 * Android lists do not mark rows that open something.
 */
private fun trailingSlot(row: WireListRow): (@Composable () -> Unit)? {
    val toggle = row.accessory == WireListAccessory.TOGGLE
    val radio = row.accessory == WireListAccessory.CHECKMARK && row.icon != null
    if (row.trailingText == null && !toggle && !radio) return null
    return {
        Row(
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            row.trailingText?.let { Text(it, style = MaterialTheme.typography.bodyMedium) }
            if (toggle) Switch(checked = row.value, onCheckedChange = null, enabled = row.enabled)
            if (radio) RadioButton(selected = row.value, onClick = null, enabled = row.enabled)
        }
    }
}

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
private fun SegmentedRow(
    row: WireListRow,
    index: Int,
    count: Int,
    onPress: () -> Unit,
    onToggle: (Boolean) -> Unit,
) {
    val scheme = MaterialTheme.colorScheme
    val shapes = ListItemDefaults.segmentedShapes(index, count)
    val tint = if (row.destructive) scheme.error else row.iconColorArgb?.toComposeColor()
    val base = ListItemDefaults.segmentedColors(containerColor = scheme.surfaceContainer)
    val colors = base.copy(
        contentColor = if (row.destructive) scheme.error else base.contentColor,
        leadingContentColor = tint ?: base.leadingContentColor,
    )
    val supporting: (@Composable () -> Unit)? = row.subtitle?.let { { Text(it) } }
    val content: @Composable () -> Unit = { Text(row.title) }
    when {
        row.accessory == WireListAccessory.TOGGLE -> SegmentedListItem(
            checked = row.value,
            onCheckedChange = onToggle,
            shapes = shapes,
            // TalkBack reads the whole row as one switch.
            modifier = Modifier.semantics { role = Role.Switch },
            enabled = row.enabled,
            leadingContent = leadingSlot(row),
            trailingContent = trailingSlot(row),
            supportingContent = supporting,
            colors = colors,
            content = content,
        )
        row.accessory == WireListAccessory.CHECKMARK && row.tappable -> SegmentedListItem(
            selected = row.value,
            onClick = onPress,
            shapes = shapes,
            modifier = Modifier.semantics { role = Role.RadioButton },
            enabled = row.enabled,
            leadingContent = leadingSlot(row),
            trailingContent = trailingSlot(row),
            supportingContent = supporting,
            colors = colors,
            content = content,
        )
        row.tappable -> SegmentedListItem(
            onClick = onPress,
            shapes = shapes,
            enabled = row.enabled,
            leadingContent = leadingSlot(row),
            trailingContent = trailingSlot(row),
            supportingContent = supporting,
            colors = colors,
            content = content,
        )
        else -> SegmentedListItem(
            shapes = shapes,
            modifier = Modifier.alpha(if (row.enabled) 1f else 0.38f),
            leadingContent = leadingSlot(row),
            trailingContent = trailingSlot(row),
            supportingContent = supporting,
            colors = colors,
            content = content,
        )
    }
}

/** An edge-to-edge row, outside a segmented group. */
@Composable
private fun PlainRow(row: WireListRow, onPress: () -> Unit, onToggle: (Boolean) -> Unit) {
    val scheme = MaterialTheme.colorScheme
    val interaction = when {
        row.accessory == WireListAccessory.TOGGLE -> Modifier.toggleable(
            value = row.value,
            enabled = row.enabled,
            role = Role.Switch,
            onValueChange = onToggle,
        )
        row.accessory == WireListAccessory.CHECKMARK && row.tappable -> Modifier.selectable(
            selected = row.value,
            enabled = row.enabled,
            role = Role.RadioButton,
            onClick = onPress,
        )
        row.tappable -> Modifier.clickable(enabled = row.enabled, role = Role.Button, onClick = onPress)
        else -> Modifier
    }
    ListItem(
        headlineContent = { Text(row.title) },
        supportingContent = row.subtitle?.let { { Text(it) } },
        leadingContent = leadingSlot(row),
        trailingContent = trailingSlot(row),
        colors = ListItemDefaults.colors(
            headlineColor = if (row.destructive) scheme.error else scheme.onSurface,
            leadingIconColor = when {
                row.destructive -> scheme.error
                else -> row.iconColorArgb?.toComposeColor() ?: scheme.onSurfaceVariant
            },
        ),
        modifier = interaction.alpha(if (row.enabled) 1f else 0.38f),
    )
}

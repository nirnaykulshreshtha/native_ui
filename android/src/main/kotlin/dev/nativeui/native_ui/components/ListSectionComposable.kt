package dev.nativeui.native_ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Check
import androidx.compose.material3.Icon
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import dev.nativeui.native_ui.bridge.WireListAccessory
import dev.nativeui.native_ui.bridge.WireListRow
import dev.nativeui.native_ui.bridge.WireListSectionProps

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
        // Expressive lists separate rows with small gaps and round the outer corners.
        Column(verticalArrangement = Arrangement.spacedBy(if (props.inset) 2.dp else 0.dp)) {
            props.rows.forEachIndexed { index, row ->
                val outer = 20.dp
                val inner = 4.dp
                val shape = if (props.inset) {
                    val top = if (index == 0) outer else inner
                    val bottom = if (index == props.rows.lastIndex) outer else inner
                    RoundedCornerShape(top, top, bottom, bottom)
                } else {
                    RoundedCornerShape(0.dp)
                }
                Row(Modifier.clip(shape)) {
                    SectionRow(row, props.inset, { onPress(index) }) { onToggle(index, it) }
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

@Composable
private fun SectionRow(
    row: WireListRow,
    inset: Boolean,
    onPress: () -> Unit,
    onToggle: (Boolean) -> Unit,
) {
    val scheme = MaterialTheme.colorScheme
    val isToggle = row.accessory == WireListAccessory.TOGGLE
    val interaction = when {
        // The whole row is one switch for TalkBack and touch.
        isToggle -> Modifier.toggleable(
            value = row.value,
            enabled = row.enabled,
            role = Role.Switch,
            onValueChange = onToggle,
        )
        row.tappable -> Modifier.clickable(enabled = row.enabled, role = Role.Button, onClick = onPress)
        else -> Modifier
    }
    val trailing: (@Composable () -> Unit)? =
        if (row.trailingText == null && row.accessory == WireListAccessory.NONE) {
            null
        } else {
            {
                Row(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    row.trailingText?.let { Text(it, style = MaterialTheme.typography.bodyMedium) }
                    when (row.accessory) {
                        WireListAccessory.NONE -> Unit
                        WireListAccessory.DISCLOSURE ->
                            Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, contentDescription = null)
                        WireListAccessory.CHECKMARK ->
                            if (row.value) Icon(Icons.Filled.Check, contentDescription = null, tint = scheme.primary)
                        WireListAccessory.TOGGLE ->
                            Switch(checked = row.value, onCheckedChange = null, enabled = row.enabled)
                    }
                }
            }
        }
    ListItem(
        supportingContent = row.subtitle?.let { { Text(it) } },
        leadingContent = row.icon?.let { { Icon(it.toImageVector(), contentDescription = null) } },
        trailingContent = trailing,
        colors = ListItemDefaults.colors(
            containerColor = if (inset) scheme.surfaceContainer else scheme.surface,
            headlineColor = if (row.destructive) scheme.error else scheme.onSurface,
            leadingIconColor = when {
                row.destructive -> scheme.error
                else -> row.iconColorArgb?.toComposeColor() ?: scheme.onSurfaceVariant
            },
        ),
        modifier = interaction.alpha(if (row.enabled) 1f else 0.38f),
    ) {
        Text(row.title)
    }
}

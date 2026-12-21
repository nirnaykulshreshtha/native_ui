package dev.nativeui.native_ui_kit.components

import androidx.compose.ui.window.DialogWindowProvider
import androidx.compose.ui.platform.LocalView
import android.os.Build
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.DialogProperties
import dev.nativeui.native_ui_kit.bridge.*
import kotlinx.coroutines.launch

/** Shows a dialog, sheet, or menu in its own window while the view exists. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun NativeDialogContent(config: WireViewConfig, props: WireDialogProps, onSelect: (Int) -> Unit) {
    var open by remember { mutableStateOf(true) }
    fun answer(index: Int) {
        if (!open) return
        open = false
        onSelect(index)
    }
    val error = MaterialTheme.colorScheme.error
    Box(Modifier.fillMaxSize()) {
        when (props.kind) {
            WireDialogKind.ALERT -> if (open) {
                AlertDialog(
                    onDismissRequest = { if (props.dismissible) answer(-1) },
                    modifier = Modifier.shared(config),
                    icon = props.icon?.let { { TokenIcon(it) } },
                    title = props.title?.let { { Text(it) } },
                    text = props.message?.let { { Text(it) } },
                    confirmButton = {
                        props.actions.forEachIndexed { index, item ->
                            if (!item.isCancel) DialogAction(item) { answer(index) }
                        }
                    },
                    // Material puts this slot before the confirming buttons.
                    dismissButton = props.actions.indexOfFirst { it.isCancel }.takeIf { it >= 0 }?.let { index ->
                        { DialogAction(props.actions[index]) { answer(index) } }
                    },
                    properties = DialogProperties(
                        dismissOnBackPress = props.dismissible,
                        dismissOnClickOutside = props.dismissible,
                    ),
                )
            }
            WireDialogKind.ACTION_SHEET -> if (open) {
                val sheet = rememberModalBottomSheetState(skipPartiallyExpanded = true)
                val scope = rememberCoroutineScope()
                ModalBottomSheet(
                    onDismissRequest = { answer(-1) },
                    modifier = Modifier.shared(config),
                    sheetState = sheet,
                ) {
                    // The system otherwise draws a pale strip behind the navigation buttons.
                    val window = (LocalView.current.parent as? DialogWindowProvider)?.window
                    SideEffect {
                        if (Build.VERSION.SDK_INT >= 29) window?.isNavigationBarContrastEnforced = false
                    }
                    props.title?.let {
                        Text(it, Modifier.padding(horizontal = 24.dp), style = MaterialTheme.typography.titleLarge)
                    }
                    props.message?.let {
                        Text(it, Modifier.padding(horizontal = 24.dp, vertical = 4.dp), color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    props.actions.forEachIndexed { index, item ->
                        ListItem(
                            headlineContent = { Text(item.title) },
                            leadingContent = item.icon?.let { { TokenIcon(it) } },
                            colors = ListItemDefaults.colors(
                                containerColor = Color.Transparent,
                                headlineColor = if (item.destructive) error else MaterialTheme.colorScheme.onSurface,
                                leadingIconColor = if (item.destructive) error else MaterialTheme.colorScheme.onSurfaceVariant,
                            ),
                            modifier = Modifier
                                .clickable(enabled = item.enabled, role = Role.Button) {
                                    scope.launch { sheet.hide() }.invokeOnCompletion { answer(index) }
                                }
                                .alpha(if (item.enabled) 1f else 0.38f),
                        )
                    }
                    Spacer(Modifier.height(16.dp))
                }
            }
            WireDialogKind.MENU -> {
                // The menu attaches to an empty anchor where the press happened.
                Box(Modifier.absoluteOffset((props.anchorX ?: 0.0).dp, (props.anchorY ?: 0.0).dp)) {
                    DropdownMenu(expanded = open, onDismissRequest = { answer(-1) }) {
                        MenuEntries(props.actions) { answer(it) }
                    }
                }
            }
        }
    }
}

@Composable
private fun DialogAction(item: WireMenuItem, onClick: () -> Unit) {
    TextButton(
        onClick = onClick,
        enabled = item.enabled,
        colors = if (item.destructive) {
            ButtonDefaults.textButtonColors(contentColor = MaterialTheme.colorScheme.error)
        } else {
            ButtonDefaults.textButtonColors()
        },
    ) { Text(item.title) }
}

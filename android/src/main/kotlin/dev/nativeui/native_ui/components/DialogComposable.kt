package dev.nativeui.native_ui.components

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
import dev.nativeui.native_ui.bridge.*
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
                        // Material places the cancel button first.
                        props.actions.withIndex().sortedByDescending { it.value.isCancel }.forEach { (index, item) ->
                            TextButton(
                                onClick = { answer(index) },
                                enabled = item.enabled,
                                colors = if (item.destructive) {
                                    ButtonDefaults.textButtonColors(contentColor = error)
                                } else {
                                    ButtonDefaults.textButtonColors()
                                },
                            ) { Text(item.title) }
                        }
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
                        Row(
                            Modifier
                                .fillMaxWidth()
                                .clickable(enabled = item.enabled, role = Role.Button) {
                                    scope.launch { sheet.hide() }.invokeOnCompletion { answer(index) }
                                }
                                .alpha(if (item.enabled) 1f else 0.38f)
                                .padding(horizontal = 24.dp, vertical = 16.dp),
                        ) { Text(item.title, color = if (item.destructive) error else Color.Unspecified) }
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

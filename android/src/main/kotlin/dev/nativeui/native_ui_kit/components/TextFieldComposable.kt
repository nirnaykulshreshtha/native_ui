package dev.nativeui.native_ui_kit.components

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.input.*
import dev.nativeui.native_ui_kit.bridge.*
import java.text.BreakIterator

/** Cuts [text] to [max] user-visible characters without splitting an emoji. */
internal fun limitText(text: String, max: Int): String {
    val characters = BreakIterator.getCharacterInstance().apply { setText(text) }
    val end = characters.next(max)
    return if (end == BreakIterator.DONE) text else text.substring(0, end)
}

@Composable
internal fun NativeTextFieldContent(
    config: WireViewConfig,
    props: WireTextFieldProps,
    onText: (String) -> Unit,
    onSubmit: (String) -> Unit,
    onFocus: (Boolean) -> Unit,
) {
    // The field owns cursor, selection, and composition. The text itself only
    // differs from props when the app changed it.
    var local by remember { mutableStateOf(TextFieldValue(props.text, TextRange(props.text.length))) }
    val value = if (local.text == props.text) {
        local
    } else {
        TextFieldValue(props.text, TextRange(local.selection.end.coerceAtMost(props.text.length)))
    }
    val requester = remember { FocusRequester() }
    val focusManager = LocalFocusManager.current
    var hasFocus by remember { mutableStateOf(false) }
    LaunchedEffect(props.focused) {
        if (props.focused && !hasFocus) requester.requestFocus()
        if (!props.focused && hasFocus) focusManager.clearFocus()
    }
    val search = props.kind == WireTextFieldKind.SEARCH
    val editor = props.kind == WireTextFieldKind.EDITOR
    val tint = props.tintArgb?.toComposeColor() ?: MaterialTheme.colorScheme.primary
    val note = props.errorText ?: props.helperText
    val submit: KeyboardActionHandler = { onSubmit(props.text) }

    val change = { next: TextFieldValue ->
        val max = props.maxLength?.toInt()
        val text = if (max == null) next.text else limitText(next.text, max)
        local = if (text == next.text) next else TextFieldValue(text, TextRange(text.length))
        if (text != props.text) onText(text)
    }
    val modifier = Modifier
        .shared(config)
        .fillMaxWidth()
        .focusRequester(requester)
        .onFocusChanged {
            if (it.isFocused != hasFocus) {
                hasFocus = it.isFocused
                onFocus(it.isFocused)
            }
        }
    val label: (@Composable () -> Unit)? = props.label?.let { { Text(it) } }
    val placeholder: (@Composable () -> Unit)? = props.placeholder?.let { { Text(it) } }
    val leading: (@Composable () -> Unit)? =
        (if (search) WireIconToken.SEARCH else props.leadingIcon)?.let { { TokenIcon(it) } }
    val trailing: (@Composable () -> Unit)? = if (search && props.text.isNotEmpty()) {
        {
            IconButton({ onText("") }) {
                TokenIcon(WireIconToken.CLOSE, description = stringResource(android.R.string.cancel))
            }
        }
    } else {
        props.trailingIcon?.let { { TokenIcon(it) } }
    }
    val prefix: (@Composable () -> Unit)? = props.prefix?.let { { Text(it) } }
    val suffix: (@Composable () -> Unit)? = props.suffix?.let { { Text(it) } }
    val supporting: (@Composable () -> Unit)? = note?.let { { Text(it) } }
    val transformation =
        if (props.secure) PasswordVisualTransformation() else VisualTransformation.None
    val options = KeyboardOptions(
        capitalization = when (props.capitalization) {
            WireCapitalization.NONE -> KeyboardCapitalization.None
            WireCapitalization.WORDS -> KeyboardCapitalization.Words
            WireCapitalization.SENTENCES -> KeyboardCapitalization.Sentences
            WireCapitalization.CHARACTERS -> KeyboardCapitalization.Characters
        },
        autoCorrectEnabled = props.autocorrect && !props.secure,
        keyboardType = when {
            props.secure && props.keyboardType == WireKeyboardType.NUMBER -> KeyboardType.NumberPassword
            props.secure -> KeyboardType.Password
            else -> when (props.keyboardType) {
                WireKeyboardType.TEXT -> KeyboardType.Text
                WireKeyboardType.EMAIL -> KeyboardType.Email
                WireKeyboardType.NUMBER -> KeyboardType.Number
                WireKeyboardType.DECIMAL -> KeyboardType.Decimal
                WireKeyboardType.PHONE -> KeyboardType.Phone
                WireKeyboardType.URL -> KeyboardType.Uri
            }
        },
        imeAction = when (props.inputAction) {
            WireInputAction.DONE -> ImeAction.Done
            WireInputAction.NEXT -> ImeAction.Next
            WireInputAction.SEARCH -> ImeAction.Search
            WireInputAction.SEND -> ImeAction.Send
            WireInputAction.GO -> ImeAction.Go
            WireInputAction.NEWLINE -> ImeAction.Default
        },
    )
    val actions = KeyboardActions(
        // Flutter moves the focus on "next"; "done" closes the keyboard.
        onDone = { submit(); focusManager.clearFocus() },
        onNext = { submit() },
        onSearch = { submit(); focusManager.clearFocus() },
        onSend = { submit() },
        onGo = { submit(); focusManager.clearFocus() },
    )
    val minLines = props.minLines.toInt()
    val maxLines = props.maxLines.toInt()
    val outlined = !search && (props.style == WireTextFieldStyle.AUTOMATIC || props.style == WireTextFieldStyle.OUTLINED)
    if (outlined) {
        OutlinedTextField(
            value, change, modifier, config.enabled, props.readOnly,
            label = label, placeholder = placeholder, leadingIcon = leading, trailingIcon = trailing,
            prefix = prefix, suffix = suffix, supportingText = supporting, isError = props.errorText != null,
            visualTransformation = transformation, keyboardOptions = options, keyboardActions = actions,
            singleLine = !editor, minLines = minLines, maxLines = maxLines,
            colors = OutlinedTextFieldDefaults.colors(
                focusedBorderColor = tint, focusedLabelColor = tint, cursorColor = tint,
            ),
        )
        return
    }
    val bare = search || props.style == WireTextFieldStyle.PLAIN
    val line = if (bare) Color.Transparent else Color.Unspecified
    val fill = when {
        search -> MaterialTheme.colorScheme.surfaceContainerHigh
        props.style == WireTextFieldStyle.PLAIN -> Color.Transparent
        else -> Color.Unspecified
    }
    TextField(
        value, change, modifier, config.enabled, props.readOnly,
        label = label, placeholder = placeholder, leadingIcon = leading, trailingIcon = trailing,
        prefix = prefix, suffix = suffix, supportingText = supporting, isError = props.errorText != null,
        visualTransformation = transformation, keyboardOptions = options, keyboardActions = actions,
        singleLine = !editor, minLines = minLines, maxLines = maxLines,
        shape = if (search) SearchBarDefaults.inputFieldShape else TextFieldDefaults.shape,
        colors = TextFieldDefaults.colors(
            focusedIndicatorColor = if (bare) line else tint,
            unfocusedIndicatorColor = line,
            disabledIndicatorColor = line,
            focusedContainerColor = fill,
            unfocusedContainerColor = fill,
            disabledContainerColor = fill,
            focusedLabelColor = tint,
            cursorColor = tint,
        ),
    )
}

private typealias KeyboardActionHandler = () -> Unit

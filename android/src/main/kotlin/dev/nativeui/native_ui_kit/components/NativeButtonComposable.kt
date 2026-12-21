package dev.nativeui.native_ui_kit.components

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.CutCornerShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Email
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.Menu
import androidx.compose.material.icons.filled.MoreVert
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Share
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.KeyboardArrowUp
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.AddCircle
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.AccountCircle
import androidx.compose.material.icons.filled.DateRange
import androidx.compose.material.icons.filled.Phone
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.LocationOn
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.ShoppingCart
import androidx.compose.material.icons.filled.ThumbUp
import androidx.compose.material.icons.automirrored.filled.List
import androidx.compose.material.icons.automirrored.filled.ExitToApp
import androidx.compose.material.icons.filled.Build
import androidx.compose.material.icons.filled.Face
import androidx.compose.material.icons.filled.FavoriteBorder
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonColors
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ButtonElevation
import androidx.compose.material3.ButtonShapes
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ElevatedButton
import androidx.compose.material3.ExperimentalMaterial3ExpressiveApi
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.LocalContentColor
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.semantics.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.nativeui.native_ui_kit.bridge.WireAndroidButtonShape
import dev.nativeui.native_ui_kit.bridge.WireAndroidButtonSize
import dev.nativeui.native_ui_kit.bridge.WireAndroidButtonStyle
import dev.nativeui.native_ui_kit.bridge.WireButtonIconPosition
import dev.nativeui.native_ui_kit.bridge.WireButtonProps
import dev.nativeui.native_ui_kit.bridge.WireButtonVariant
import dev.nativeui.native_ui_kit.bridge.WireFontWeight
import dev.nativeui.native_ui_kit.bridge.WireIconToken
import dev.nativeui.native_ui_kit.bridge.WirePressedEvent
import dev.nativeui.native_ui_kit.bridge.WireViewConfig
import dev.nativeui.native_ui_kit.state.NativeViewState
import dev.nativeui.native_ui_kit.theme.LocalReduceMotion

/** Emits a press unless the button is loading. */
internal fun NativeViewState.emitPressed() {
    val props = config?.props as? WireButtonProps ?: return
    if (!props.loading) emit(WirePressedEvent())
}

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeButtonContent(
    config: WireViewConfig,
    props: WireButtonProps,
    fillMaxWidth: Boolean,
    onClick: () -> Unit,
) {
    val androidOpts = props.androidOptions
    val reduceMotion = LocalReduceMotion.current

    val style = androidOpts?.style ?: when (props.variant) {
        WireButtonVariant.AUTOMATIC,
        WireButtonVariant.FILLED,
        WireButtonVariant.GLASS_PROMINENT,
        -> WireAndroidButtonStyle.FILLED
        WireButtonVariant.TONAL,
        WireButtonVariant.GLASS,
        -> WireAndroidButtonStyle.TONAL
        WireButtonVariant.ELEVATED -> WireAndroidButtonStyle.ELEVATED
        WireButtonVariant.OUTLINED -> WireAndroidButtonStyle.OUTLINED
        WireButtonVariant.TEXT -> WireAndroidButtonStyle.TEXT
    }

    val containerHeight: Dp = when (androidOpts?.size) {
        WireAndroidButtonSize.EXTRA_SMALL -> ButtonDefaults.ExtraSmallContainerHeight
        WireAndroidButtonSize.SMALL, null -> ButtonDefaults.MinHeight
        WireAndroidButtonSize.MEDIUM -> ButtonDefaults.MediumContainerHeight
        WireAndroidButtonSize.LARGE -> ButtonDefaults.LargeContainerHeight
        WireAndroidButtonSize.EXTRA_LARGE -> ButtonDefaults.ExtraLargeContainerHeight
    }

    val defaultShapes = ButtonDefaults.shapesFor(containerHeight)
    val restShape = resolveShape(
        kind = androidOpts?.shape ?: WireAndroidButtonShape.AUTOMATIC,
        radiusDp = androidOpts?.cornerRadius,
        defaultShape = defaultShapes.shape,
    )
    val pressedShape = when {
        reduceMotion || androidOpts?.pressedShape == WireAndroidButtonShape.NONE -> restShape
        androidOpts?.pressedShape == null ||
            androidOpts.pressedShape == WireAndroidButtonShape.AUTOMATIC -> defaultShapes.pressedShape
        else -> resolveShape(
            kind = androidOpts.pressedShape,
            radiusDp = androidOpts.pressedCornerRadius,
            defaultShape = defaultShapes.pressedShape,
        )
    }
    val shapes: ButtonShapes = ButtonDefaults.shapes(
        shape = restShape,
        pressedShape = pressedShape,
    )

    val effectiveEnabled = config.enabled && !props.loading
    val colors = resolveButtonColors(style = style, props = props)
    val elevation = resolveButtonElevation(style = style, props = props)
    val border = resolveBorderStroke(style = style, effectiveEnabled = effectiveEnabled, props = props)

    val hasLabel = !props.label.isNullOrEmpty()
    val hasVisualIndicator = props.loading || props.icon != null
    val hasLeadingVisual = hasVisualIndicator &&
        (props.loading || props.iconPosition == WireButtonIconPosition.LEADING)
    val hasTrailingVisual = !props.loading && props.icon != null &&
        props.iconPosition == WireButtonIconPosition.TRAILING

    val contentPadding: PaddingValues = androidOpts?.contentPadding?.let { pad ->
        PaddingValues(
            start = pad.start.dp,
            top = pad.top.dp,
            end = pad.end.dp,
            bottom = pad.bottom.dp,
        )
    } ?: if (!hasLabel) {
        PaddingValues(horizontal = 12.dp, vertical = 8.dp)
    } else {
        ButtonDefaults.contentPaddingFor(
            buttonHeight = containerHeight,
            hasStartIcon = hasLeadingVisual,
            hasEndIcon = hasTrailingVisual,
        )
    }

    val iconSize = (androidOpts?.iconSize?.toFloat()?.dp)
        ?: ButtonDefaults.iconSizeFor(containerHeight)
    val iconSpacing = (androidOpts?.iconSpacing?.toFloat()?.dp)
        ?: ButtonDefaults.iconSpacingFor(containerHeight)

    val baseTextStyle = ButtonDefaults.textStyleFor(containerHeight)
    val textStyle = baseTextStyle.copy(
        fontSize = androidOpts?.fontSize?.sp ?: baseTextStyle.fontSize,
        fontWeight = androidOpts?.fontWeight?.toComposeWeight() ?: baseTextStyle.fontWeight,
    )

    val semanticsModifier = Modifier.semantics(mergeDescendants = true) {
        role = Role.Button
        config.semanticLabel?.let { contentDescription = it }
        when {
            props.loading -> stateDescription = "Loading"
            config.semanticHint != null -> stateDescription = config.semanticHint
        }
        config.testId?.let { testTag = it }
    }

    val sizeModifier = Modifier
        .defaultMinSize(
            minWidth = if (!hasLabel) containerHeight else ButtonDefaults.MinWidth,
            minHeight = containerHeight,
        )
        .let { if (fillMaxWidth) it.fillMaxWidth() else it }
        .then(semanticsModifier)

    val buttonContent: @Composable androidx.compose.foundation.layout.RowScope.() -> Unit = {
        if (props.loading) {
            CircularProgressIndicator(
                modifier = Modifier.size(iconSize),
                strokeWidth = 2.dp,
                color = LocalContentColor.current,
            )
            if (hasLabel) {
                Spacer(modifier = Modifier.width(iconSpacing))
            }
        } else if (props.icon != null && props.iconPosition == WireButtonIconPosition.LEADING) {
            Icon(
                imageVector = props.icon.toImageVector(),
                contentDescription = null,
                modifier = Modifier.size(iconSize),
            )
            if (hasLabel) {
                Spacer(modifier = Modifier.width(iconSpacing))
            }
        }

        val labelText = props.label
        if (!labelText.isNullOrEmpty()) {
            Text(
                text = labelText,
                style = textStyle,
                maxLines = androidOpts?.maxLines?.toInt() ?: Int.MAX_VALUE,
                softWrap = androidOpts?.softWrap ?: true,
                overflow = TextOverflow.Ellipsis,
            )
        }

        if (!props.loading && props.icon != null &&
            props.iconPosition == WireButtonIconPosition.TRAILING
        ) {
            if (hasLabel) {
                Spacer(modifier = Modifier.width(iconSpacing))
            }
            Icon(
                imageVector = props.icon.toImageVector(),
                contentDescription = null,
                modifier = Modifier.size(iconSize),
            )
        }
    }

    when (style) {
        WireAndroidButtonStyle.FILLED -> Button(
            onClick = onClick,
            shapes = shapes,
            modifier = sizeModifier,
            enabled = effectiveEnabled,
            colors = colors,
            elevation = elevation,
            border = border,
            contentPadding = contentPadding,
            content = buttonContent,
        )
        WireAndroidButtonStyle.TONAL -> FilledTonalButton(
            onClick = onClick,
            shapes = shapes,
            modifier = sizeModifier,
            enabled = effectiveEnabled,
            colors = colors,
            elevation = elevation,
            border = border,
            contentPadding = contentPadding,
            content = buttonContent,
        )
        WireAndroidButtonStyle.ELEVATED -> ElevatedButton(
            onClick = onClick,
            shapes = shapes,
            modifier = sizeModifier,
            enabled = effectiveEnabled,
            colors = colors,
            elevation = elevation,
            border = border,
            contentPadding = contentPadding,
            content = buttonContent,
        )
        WireAndroidButtonStyle.OUTLINED -> OutlinedButton(
            onClick = onClick,
            shapes = shapes,
            modifier = sizeModifier,
            enabled = effectiveEnabled,
            colors = colors,
            elevation = elevation,
            border = border,
            contentPadding = contentPadding,
            content = buttonContent,
        )
        WireAndroidButtonStyle.TEXT -> TextButton(
            onClick = onClick,
            shapes = shapes,
            modifier = sizeModifier,
            enabled = effectiveEnabled,
            colors = colors,
            elevation = elevation,
            border = border,
            contentPadding = contentPadding,
            content = buttonContent,
        )
    }
}

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
private fun resolveShape(
    kind: WireAndroidButtonShape,
    radiusDp: Double?,
    defaultShape: Shape,
): Shape {
    return when (kind) {
        WireAndroidButtonShape.AUTOMATIC,
        WireAndroidButtonShape.NONE,
        -> defaultShape
        WireAndroidButtonShape.PILL -> CircleShape
        WireAndroidButtonShape.SQUARE -> ButtonDefaults.squareShape
        WireAndroidButtonShape.ROUNDED -> RoundedCornerShape((radiusDp ?: 12.0).dp)
        WireAndroidButtonShape.CUT -> CutCornerShape((radiusDp ?: 12.0).dp)
    }
}

@Composable
private fun resolveButtonColors(
    style: WireAndroidButtonStyle,
    props: WireButtonProps,
): ButtonColors {
    val baseColors = when (style) {
        WireAndroidButtonStyle.FILLED -> ButtonDefaults.buttonColors()
        WireAndroidButtonStyle.TONAL -> ButtonDefaults.filledTonalButtonColors()
        WireAndroidButtonStyle.ELEVATED -> ButtonDefaults.elevatedButtonColors()
        WireAndroidButtonStyle.OUTLINED -> ButtonDefaults.outlinedButtonColors()
        WireAndroidButtonStyle.TEXT -> ButtonDefaults.textButtonColors()
    }

    val explicit = props.androidOptions?.colors
    val tintArgb = props.tintColorArgb

    val tintedContainer = when {
        explicit?.containerColorArgb != null -> Color(explicit.containerColorArgb.toInt())
        tintArgb != null && style == WireAndroidButtonStyle.FILLED -> Color(tintArgb.toInt())
        tintArgb != null && style == WireAndroidButtonStyle.TONAL -> Color(tintArgb.toInt()).copy(alpha = 0.16f)
        else -> Color.Unspecified
    }
    val tintedContent = when {
        explicit?.contentColorArgb != null -> Color(explicit.contentColorArgb.toInt())
        tintArgb != null && style == WireAndroidButtonStyle.FILLED -> {
            val bg = Color(tintArgb.toInt())
            if (bg.luminance() > 0.45f) Color.Black else Color.White
        }
        tintArgb != null -> Color(tintArgb.toInt())
        else -> Color.Unspecified
    }
    val disabledContainer = explicit?.disabledContainerColorArgb?.let { Color(it.toInt()) } ?: Color.Unspecified
    val disabledContent = explicit?.disabledContentColorArgb?.let { Color(it.toInt()) } ?: Color.Unspecified

    return baseColors.copy(
        containerColor = tintedContainer,
        contentColor = tintedContent,
        disabledContainerColor = disabledContainer,
        disabledContentColor = disabledContent,
    )
}

@Composable
private fun resolveButtonElevation(
    style: WireAndroidButtonStyle,
    props: WireButtonProps,
): ButtonElevation? {
    val custom = props.androidOptions?.elevation
    if (custom == null) {
        return when (style) {
            WireAndroidButtonStyle.FILLED -> ButtonDefaults.buttonElevation()
            WireAndroidButtonStyle.TONAL -> ButtonDefaults.filledTonalButtonElevation()
            WireAndroidButtonStyle.ELEVATED -> ButtonDefaults.elevatedButtonElevation()
            WireAndroidButtonStyle.OUTLINED,
            WireAndroidButtonStyle.TEXT,
            -> null
        }
    }
    return ButtonDefaults.buttonElevation(
        defaultElevation = (custom.defaultElevation ?: 0.0).dp,
        pressedElevation = (custom.pressedElevation ?: 0.0).dp,
        focusedElevation = (custom.focusedElevation ?: 0.0).dp,
        hoveredElevation = (custom.hoveredElevation ?: 1.0).dp,
        disabledElevation = (custom.disabledElevation ?: 0.0).dp,
    )
}

@Composable
private fun resolveBorderStroke(
    style: WireAndroidButtonStyle,
    effectiveEnabled: Boolean,
    props: WireButtonProps,
): BorderStroke? {
    val custom = props.androidOptions?.border
    if (custom != null) {
        return BorderStroke(custom.width.dp, Color(custom.colorArgb.toInt()))
    }
    if (style == WireAndroidButtonStyle.OUTLINED) {
        val tint = props.tintColorArgb
        return if (tint != null && effectiveEnabled) {
            BorderStroke(1.dp, Color(tint.toInt()).copy(alpha = 0.6f))
        } else if (tint != null) {
            BorderStroke(1.dp, MaterialTheme.colorScheme.onSurface.copy(alpha = 0.12f))
        } else {
            ButtonDefaults.outlinedButtonBorder(enabled = effectiveEnabled)
        }
    }
    return null
}

internal fun WireFontWeight.toComposeWeight(): FontWeight {
    return when (this) {
        WireFontWeight.ULTRA_LIGHT -> FontWeight.Thin
        WireFontWeight.THIN -> FontWeight.ExtraLight
        WireFontWeight.LIGHT -> FontWeight.Light
        WireFontWeight.REGULAR -> FontWeight.Normal
        WireFontWeight.MEDIUM -> FontWeight.Medium
        WireFontWeight.SEMIBOLD -> FontWeight.SemiBold
        WireFontWeight.BOLD -> FontWeight.Bold
        WireFontWeight.HEAVY -> FontWeight.ExtraBold
        WireFontWeight.BLACK -> FontWeight.Black
    }
}

internal fun WireIconToken.toImageVector(): ImageVector {
    return when (this) {
        WireIconToken.ADD -> Icons.Filled.Add
        WireIconToken.ARROW_FORWARD -> Icons.AutoMirrored.Filled.ArrowForward
        WireIconToken.ARROW_BACK -> Icons.AutoMirrored.Filled.ArrowBack
        WireIconToken.CHECK -> Icons.Filled.Check
        WireIconToken.CLOSE -> Icons.Filled.Close
        WireIconToken.DELETE -> Icons.Filled.Delete
        WireIconToken.EDIT -> Icons.Filled.Edit
        WireIconToken.FAVORITE -> Icons.Filled.Favorite
        WireIconToken.HOME -> Icons.Filled.Home
        WireIconToken.INFO -> Icons.Filled.Info
        WireIconToken.MAIL -> Icons.Filled.Email
        WireIconToken.MENU -> Icons.Filled.Menu
        WireIconToken.MORE_VERT -> Icons.Filled.MoreVert
        WireIconToken.NOTIFICATIONS -> Icons.Filled.Notifications
        WireIconToken.PERSON -> Icons.Filled.Person
        WireIconToken.PLAY -> Icons.Filled.PlayArrow
        WireIconToken.REFRESH -> Icons.Filled.Refresh
        WireIconToken.SEARCH -> Icons.Filled.Search
        WireIconToken.SETTINGS -> Icons.Filled.Settings
        WireIconToken.SHARE -> Icons.Filled.Share
        WireIconToken.STAR -> Icons.Filled.Star
        WireIconToken.WARNING -> Icons.Filled.Warning
        WireIconToken.CHEVRON_BACK -> Icons.AutoMirrored.Filled.KeyboardArrowLeft
        WireIconToken.CHEVRON_FORWARD -> Icons.AutoMirrored.Filled.KeyboardArrowRight
        WireIconToken.CHEVRON_UP -> Icons.Filled.KeyboardArrowUp
        WireIconToken.CHEVRON_DOWN -> Icons.Filled.KeyboardArrowDown
        WireIconToken.ADD_CIRCLE -> Icons.Filled.AddCircle
        WireIconToken.CHECK_CIRCLE -> Icons.Filled.CheckCircle
        WireIconToken.ACCOUNT -> Icons.Filled.AccountCircle
        WireIconToken.CALENDAR -> Icons.Filled.DateRange
        WireIconToken.PHONE -> Icons.Filled.Phone
        WireIconToken.LOCK -> Icons.Filled.Lock
        WireIconToken.LOCATION -> Icons.Filled.LocationOn
        WireIconToken.SEND -> Icons.AutoMirrored.Filled.Send
        WireIconToken.CART -> Icons.Filled.ShoppingCart
        WireIconToken.LIKE -> Icons.Filled.ThumbUp
        WireIconToken.LIST -> Icons.AutoMirrored.Filled.List
        WireIconToken.LOGOUT -> Icons.AutoMirrored.Filled.ExitToApp
        WireIconToken.TOOLS -> Icons.Filled.Build
        WireIconToken.FACE -> Icons.Filled.Face
        WireIconToken.FAVORITE_OUTLINE -> Icons.Filled.FavoriteBorder
    }
}

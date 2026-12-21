package dev.nativeui.native_ui_kit.components

import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.DividerDefaults
import androidx.compose.material3.ExperimentalMaterial3ExpressiveApi
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.VerticalDivider
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.nativeui.native_ui_kit.bridge.WireDividerProps
import dev.nativeui.native_ui_kit.bridge.WireIconProps
import dev.nativeui.native_ui_kit.bridge.WireSurfaceProps
import dev.nativeui.native_ui_kit.bridge.WireSurfaceStyle
import dev.nativeui.native_ui_kit.bridge.WireTextAlign
import dev.nativeui.native_ui_kit.bridge.WireTextProps
import dev.nativeui.native_ui_kit.bridge.WireTextRole
import dev.nativeui.native_ui_kit.bridge.WireViewConfig

internal fun Long.toComposeColor(): Color = Color(toInt())

private fun Modifier.testId(config: WireViewConfig): Modifier =
    config.testId?.let { testTag(it) } ?: this

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeTextContent(config: WireViewConfig, props: WireTextProps) {
    val type = MaterialTheme.typography
    val style = if (props.emphasized) {
        when (props.role) {
            WireTextRole.DISPLAY -> type.displaySmallEmphasized
            WireTextRole.HEADLINE -> type.headlineMediumEmphasized
            WireTextRole.TITLE -> type.titleLargeEmphasized
            WireTextRole.BODY -> type.bodyLargeEmphasized
            WireTextRole.LABEL -> type.labelLargeEmphasized
            WireTextRole.CAPTION -> type.bodySmallEmphasized
        }
    } else {
        when (props.role) {
            WireTextRole.DISPLAY -> type.displaySmall
            WireTextRole.HEADLINE -> type.headlineMedium
            WireTextRole.TITLE -> type.titleLarge
            WireTextRole.BODY -> type.bodyLarge
            WireTextRole.LABEL -> type.labelLarge
            WireTextRole.CAPTION -> type.bodySmall
        }
    }
    Text(
        text = props.text,
        style = style.copy(
            fontSize = props.fontSize?.sp ?: style.fontSize,
            fontWeight = props.fontWeight?.toComposeWeight() ?: style.fontWeight,
        ),
        color = props.colorArgb?.toComposeColor() ?: MaterialTheme.colorScheme.onSurface,
        textAlign = when (props.align) {
            WireTextAlign.START -> TextAlign.Start
            WireTextAlign.CENTER -> TextAlign.Center
            WireTextAlign.END -> TextAlign.End
        },
        maxLines = props.maxLines?.toInt() ?: Int.MAX_VALUE,
        overflow = TextOverflow.Ellipsis,
        modifier = Modifier
            .testId(config)
            .let { if (config.fillWidth) it.fillMaxWidth() else it }
            .semantics { if (props.isHeading) heading() },
    )
}

@Composable
internal fun NativeIconContent(config: WireViewConfig, props: WireIconProps) {
    Icon(
        imageVector = props.icon.toImageVector(),
        contentDescription = config.semanticLabel,
        tint = props.colorArgb?.toComposeColor() ?: MaterialTheme.colorScheme.onSurface,
        modifier = Modifier.testId(config).size(props.size.dp),
    )
}

@Composable
internal fun NativeDividerContent(props: WireDividerProps) {
    val thickness = props.thickness?.dp ?: DividerDefaults.Thickness
    val color = props.colorArgb?.toComposeColor() ?: DividerDefaults.color
    if (props.vertical) {
        VerticalDivider(thickness = thickness, color = color)
    } else {
        HorizontalDivider(thickness = thickness, color = color)
    }
}

/** Surface behind Flutter content. Android has no glass, so it uses a tonal surface. */
@Composable
internal fun NativeSurfaceContent(props: WireSurfaceProps) {
    val scheme = MaterialTheme.colorScheme
    val radius = props.cornerRadius?.dp
    val shape = when {
        props.style == WireSurfaceStyle.SHEET && radius != null ->
            RoundedCornerShape(topStart = radius, topEnd = radius)
        else -> radius?.let { RoundedCornerShape(it) } ?: CardDefaults.shape
    }
    val target = props.colorArgb?.toComposeColor()
        ?: when (props.style) {
            WireSurfaceStyle.FILLED -> scheme.surfaceContainerHighest
            WireSurfaceStyle.ELEVATED -> scheme.surfaceContainerLow
            WireSurfaceStyle.OUTLINED -> scheme.surface
            WireSurfaceStyle.SHEET -> scheme.surfaceContainerLow
            WireSurfaceStyle.GLASS ->
                props.glass?.tintArgb?.toComposeColor() ?: scheme.surfaceContainerHigh
        }
    val color by animateColorAsState(target, label = "surface")
    Surface(
        modifier = Modifier.fillMaxSize(),
        shape = shape,
        color = color,
        shadowElevation = if (props.style == WireSurfaceStyle.ELEVATED) (props.elevation ?: 1.0).dp else 0.dp,
        border = if (props.style == WireSurfaceStyle.OUTLINED) BorderStroke(1.dp, scheme.outlineVariant) else null,
        content = {},
    )
}

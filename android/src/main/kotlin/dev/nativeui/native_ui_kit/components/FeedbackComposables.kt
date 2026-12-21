package dev.nativeui.native_ui_kit.components

import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.takeOrElse
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import dev.nativeui.native_ui_kit.bridge.*

@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeProgressContent(config: WireViewConfig, props: WireProgressProps) {
    val color = props.colorArgb?.toComposeColor() ?: Color.Unspecified
    val track = props.trackArgb?.toComposeColor() ?: Color.Unspecified
    val modifier = Modifier.shared(config)
    val size = (props.size ?: 48.0).dp
    val animated by androidx.compose.animation.core.animateFloatAsState(
        props.value?.toFloat() ?: 0f,
        MaterialTheme.motionScheme.slowEffectsSpec(),
        label = "progress",
    )
    val progress = { animated }
    val determinate = props.value != null
    when (props.kind) {
        WireProgressKind.LOADING ->
            LoadingIndicator(modifier.size(size), color.takeOrElse { LoadingIndicatorDefaults.indicatorColor })
        WireProgressKind.CONTAINED_LOADING -> ContainedLoadingIndicator(
            modifier.size(size),
            track.takeOrElse { LoadingIndicatorDefaults.containedContainerColor },
            color.takeOrElse { LoadingIndicatorDefaults.containedIndicatorColor },
        )
        WireProgressKind.LINEAR -> {
            val wide = modifier.fillMaxWidth()
            if (props.wavy) {
                val fill = color.takeOrElse { WavyProgressIndicatorDefaults.indicatorColor }
                val rail = track.takeOrElse { WavyProgressIndicatorDefaults.trackColor }
                if (determinate) {
                    LinearWavyProgressIndicator(progress, wide, fill, rail)
                } else {
                    LinearWavyProgressIndicator(wide, fill, rail)
                }
            } else {
                val fill = color.takeOrElse { ProgressIndicatorDefaults.linearColor }
                val rail = track.takeOrElse { ProgressIndicatorDefaults.linearTrackColor }
                if (determinate) {
                    LinearProgressIndicator(progress, wide, fill, rail)
                } else {
                    LinearProgressIndicator(wide, fill, rail)
                }
            }
        }
        WireProgressKind.CIRCULAR -> {
            if (props.wavy) {
                val fill = color.takeOrElse { WavyProgressIndicatorDefaults.indicatorColor }
                val rail = track.takeOrElse { WavyProgressIndicatorDefaults.trackColor }
                if (determinate) {
                    CircularWavyProgressIndicator(progress, modifier, fill, rail)
                } else {
                    CircularWavyProgressIndicator(modifier, fill, rail)
                }
            } else {
                val fill = color.takeOrElse { ProgressIndicatorDefaults.circularColor }
                if (determinate) {
                    CircularProgressIndicator(
                        progress, modifier, fill,
                        trackColor = track.takeOrElse { ProgressIndicatorDefaults.circularDeterminateTrackColor },
                    )
                } else {
                    CircularProgressIndicator(modifier, fill)
                }
            }
        }
    }
}

@Composable
internal fun NativeBadgeContent(config: WireViewConfig, props: WireBadgeProps) {
    val color = props.colorArgb?.toComposeColor() ?: BadgeDefaults.containerColor
    val label = props.label
    if (label == null) {
        Badge(Modifier.shared(config), containerColor = color)
    } else {
        Badge(Modifier.shared(config), containerColor = color) { Text(label) }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun NativeBannerContent(config: WireViewConfig, props: WireBannerProps, onPress: (Int) -> Unit) {
    val tint = props.tintArgb?.toComposeColor()
    val close = stringResource(android.R.string.cancel)
    when (props.kind) {
        WireBannerKind.TOOLTIP -> Surface(
            color = TooltipDefaults.plainTooltipContainerColor,
            contentColor = TooltipDefaults.plainTooltipContentColor,
            shape = TooltipDefaults.plainTooltipContainerShape,
            modifier = Modifier.shared(config),
        ) {
            Text(
                props.message,
                style = MaterialTheme.typography.bodySmall,
                modifier = Modifier.padding(horizontal = 8.dp, vertical = 6.dp),
            )
        }
        // The box drops the full-width minimum, which the snackbar would otherwise
        // also apply to its action.
        WireBannerKind.SNACKBAR -> Box(Modifier.fillMaxWidth(), Alignment.Center) {
            Snackbar(
                modifier = Modifier.shared(config),
                action = props.actionLabel?.let {
                    {
                        TextButton(
                            onClick = { onPress(0) },
                            colors = ButtonDefaults.textButtonColors(contentColor = SnackbarDefaults.actionColor),
                        ) { Text(it) }
                    }
                },
                dismissAction = if (!props.closable) null else {
                    { IconButton({ onPress(-1) }) { TokenIcon(WireIconToken.CLOSE, description = close) } }
                },
            ) {
                // The action sits after the message, so the message takes the free width.
                Row(
                    Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    TokenIcon(props.icon)
                    Text(props.message)
                }
            }
        }
        WireBannerKind.BANNER -> Surface(
            color = tint?.copy(alpha = 0.16f) ?: MaterialTheme.colorScheme.secondaryContainer,
            contentColor = MaterialTheme.colorScheme.onSecondaryContainer,
            shape = MaterialTheme.shapes.large,
            modifier = Modifier.shared(config).fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite },
        ) {
            Row(
                Modifier.padding(start = 16.dp, end = 8.dp, top = 8.dp, bottom = 8.dp).heightIn(min = 48.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                props.icon?.let {
                    Icon(it.toImageVector(), contentDescription = null, tint = tint ?: LocalContentColor.current)
                }
                Column(Modifier.weight(1f)) {
                    props.title?.let { Text(it, style = MaterialTheme.typography.titleMedium) }
                    Text(props.message, style = MaterialTheme.typography.bodyMedium)
                }
                props.actionLabel?.let { TextButton({ onPress(0) }) { Text(it) } }
                if (props.closable) {
                    IconButton({ onPress(-1) }) { TokenIcon(WireIconToken.CLOSE, description = close) }
                }
            }
        }
    }
}

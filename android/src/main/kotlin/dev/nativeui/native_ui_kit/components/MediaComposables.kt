package dev.nativeui.native_ui_kit.components

import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.animation.Crossfade
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.material3.carousel.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.*
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.nativeui.native_ui_kit.assets.NativeImageLoader
import dev.nativeui.native_ui_kit.bridge.*

@Composable
internal fun NativeRichTextContent(config: WireViewConfig, props: WireRichTextProps, onPress: (Int) -> Unit) {
    val type = MaterialTheme.typography
    val link = MaterialTheme.colorScheme.primary
    val latestPress by rememberUpdatedState(onPress)
    val text = remember(props.spans, link) {
        buildAnnotatedString {
            props.spans.forEachIndexed { index, span ->
                val decorations = listOfNotNull(
                    TextDecoration.Underline.takeIf { span.underline },
                    TextDecoration.LineThrough.takeIf { span.strikethrough },
                )
                val style = SpanStyle(
                    color = span.colorArgb?.toComposeColor() ?: if (span.tappable) link else Color.Unspecified,
                    fontSize = span.fontSize?.sp ?: TextUnit.Unspecified,
                    fontWeight = span.fontWeight?.toComposeWeight(),
                    fontStyle = if (span.italic) FontStyle.Italic else null,
                    textDecoration = if (decorations.isEmpty()) null else TextDecoration.combine(decorations),
                )
                if (span.tappable) {
                    withLink(LinkAnnotation.Clickable("$index", TextLinkStyles(style)) { latestPress(index) }) {
                        append(span.text)
                    }
                } else {
                    withStyle(style) { append(span.text) }
                }
            }
        }
    }
    Text(
        text,
        style = when (props.role) {
            WireTextRole.DISPLAY -> type.displaySmall
            WireTextRole.HEADLINE -> type.headlineMedium
            WireTextRole.TITLE -> type.titleLarge
            WireTextRole.BODY -> type.bodyLarge
            WireTextRole.LABEL -> type.labelLarge
            WireTextRole.CAPTION -> type.bodySmall
        },
        color = MaterialTheme.colorScheme.onSurface,
        textAlign = when (props.align) {
            WireTextAlign.START -> TextAlign.Start
            WireTextAlign.CENTER -> TextAlign.Center
            WireTextAlign.END -> TextAlign.End
        },
        maxLines = props.maxLines?.toInt() ?: Int.MAX_VALUE,
        overflow = TextOverflow.Ellipsis,
        modifier = Modifier.shared(config).let { if (config.fillWidth) it.fillMaxWidth() else it },
    )
}

private sealed interface ImageState {
    data object Loading : ImageState
    data object Failed : ImageState
    data class Ready(val bitmap: ImageBitmap) : ImageState
}

@Composable
private fun LoadedImage(
    loader: NativeImageLoader,
    source: WireImageSource,
    fit: WireImageFit,
    modifier: Modifier,
    tint: Color? = null,
    onLoaded: ((Boolean) -> Unit)? = null,
) {
    val context = LocalContext.current
    val latestLoaded by rememberUpdatedState(onLoaded)
    val state by produceState<ImageState>(ImageState.Loading, source) {
        val bitmap = loader.load(context, source)
        value = bitmap?.let { ImageState.Ready(it) } ?: ImageState.Failed
        latestLoaded?.invoke(bitmap != null)
    }
    Crossfade(state, modifier, label = "image") { current ->
        when (current) {
            is ImageState.Ready -> Image(
                current.bitmap,
                contentDescription = null,
                contentScale = when (fit) {
                    WireImageFit.CONTAIN -> ContentScale.Fit
                    WireImageFit.COVER -> ContentScale.Crop
                    WireImageFit.FILL -> ContentScale.FillBounds
                },
                colorFilter = tint?.let { ColorFilter.tint(it) },
                modifier = Modifier.fillMaxSize(),
            )
            else -> Box(
                Modifier.fillMaxSize().background(MaterialTheme.colorScheme.surfaceContainerHighest),
                contentAlignment = Alignment.Center,
            ) {
                if (current == ImageState.Failed) TokenIcon(WireIconToken.WARNING)
            }
        }
    }
}

@Composable
internal fun NativeImageContent(
    config: WireViewConfig,
    props: WireImageProps,
    loader: NativeImageLoader,
    onLoaded: (Boolean) -> Unit,
) {
    LoadedImage(
        loader, props.source, props.fit,
        Modifier
            .shared(config)
            .semantics { if (config.semanticLabel != null) role = Role.Image }
            .fillMaxSize()
            .clip(RoundedCornerShape(props.cornerRadius.dp)),
        props.tintArgb?.toComposeColor(),
        onLoaded,
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun NativeCarouselContent(
    config: WireViewConfig,
    props: WireCarouselProps,
    loader: NativeImageLoader,
    onPress: (Int) -> Unit,
) {
    val count by rememberUpdatedState(props.items.size)
    val state = rememberCarouselState { count }
    val modifier = Modifier.shared(config).fillMaxWidth().height(props.height.dp)
    val padding = PaddingValues(horizontal = props.contentInset.dp)
    val content: @Composable CarouselItemScope.(Int) -> Unit = { index ->
        props.items.getOrNull(index)?.let { item ->
            val rightToLeft = LocalLayoutDirection.current == LayoutDirection.Rtl
            // Cards are clipped, not resized: the caption follows the visible
            // edge and fades out on cards too narrow to read.
            val caption = Modifier.graphicsLayer {
                val info = carouselItemDrawInfo
                translationX = if (rightToLeft) info.maskRect.right - size.width else info.maskRect.left
                alpha = (info.maskRect.width / 96.dp.toPx() - 0.5f).coerceIn(0f, 1f)
            }
            CarouselCard(
                item, loader, Modifier.maskClip(RoundedCornerShape(props.cornerRadius.dp)), caption,
            ) { onPress(index) }
        }
    }
    when (props.kind) {
        WireCarouselKind.HERO -> HorizontalCenteredHeroCarousel(
            state, modifier, itemSpacing = props.spacing.dp, contentPadding = padding, content = content,
        )
        WireCarouselKind.MULTI_BROWSE -> HorizontalMultiBrowseCarousel(
            state, props.itemWidth.dp, modifier, itemSpacing = props.spacing.dp, contentPadding = padding,
            content = content,
        )
        WireCarouselKind.UNCONTAINED -> HorizontalUncontainedCarousel(
            state, props.itemWidth.dp, modifier, itemSpacing = props.spacing.dp, contentPadding = padding,
            content = content,
        )
    }
}

@Composable
private fun CarouselCard(
    item: WireCarouselItem,
    loader: NativeImageLoader,
    modifier: Modifier,
    captionModifier: Modifier,
    onClick: () -> Unit,
) {
    val background = item.colorArgb?.toComposeColor() ?: MaterialTheme.colorScheme.surfaceContainerHighest
    Box(
        modifier
            .fillMaxSize()
            .background(background)
            .clickable(role = Role.Button, onClick = onClick)
            .semantics { item.semanticLabel?.let { contentDescription = it } },
    ) {
        item.image?.let { LoadedImage(loader, it, WireImageFit.COVER, Modifier.fillMaxSize()) }
        if (item.title != null || item.subtitle != null) {
            Column(
                Modifier
                    .align(Alignment.BottomStart)
                    .fillMaxWidth()
                    .background(Brush.verticalGradient(listOf(Color.Transparent, Color.Black.copy(alpha = 0.55f))))
                    .then(captionModifier)
                    .padding(16.dp),
            ) {
                item.title?.let {
                    Text(it, color = Color.White, style = MaterialTheme.typography.titleMedium, maxLines = 1, softWrap = false)
                }
                item.subtitle?.let {
                    Text(it, color = Color.White, style = MaterialTheme.typography.bodyMedium, maxLines = 1, softWrap = false)
                }
            }
        }
    }
}

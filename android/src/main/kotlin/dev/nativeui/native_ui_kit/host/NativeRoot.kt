package dev.nativeui.native_ui_kit.host

import androidx.compose.material3.ExperimentalMaterial3ExpressiveApi
import androidx.compose.runtime.Composable
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Constraints
import dev.nativeui.native_ui_kit.bridge.*
import dev.nativeui.native_ui_kit.components.*
import dev.nativeui.native_ui_kit.state.NativeViewState
import dev.nativeui.native_ui_kit.theme.NativeComposeThemeWrapper
import kotlin.math.roundToInt

/**
 * Root of every hosted component: applies the shared theme, measures the
 * component's natural size for Flutter, and renders the component described by
 * the current config.
 */
@OptIn(ExperimentalMaterial3ExpressiveApi::class)
@Composable
internal fun NativeRoot(viewState: NativeViewState) {
    val config = viewState.config ?: return
    val props = config.props
    val buttonOpts = (props as? WireButtonProps)?.androidOptions

    NativeComposeThemeWrapper(
        theme = config.theme,
        overrideMotionScheme = buttonOpts?.motionScheme,
        overrideUseDynamicColor = buttonOpts?.useDynamicColor,
    ) {
        val density = LocalDensity.current
        val maxConstraintPx = viewState.constraintMaxWidthDp?.let {
            (it.toFloat() * density.density).roundToInt().coerceAtLeast(1)
        }
        val maxHeightConstraintPx = viewState.constraintMaxHeightDp?.let {
            (it.toFloat() * density.density).roundToInt().coerceAtLeast(1)
        }
        val fillMaxWidth = config.fillWidth ||
            buttonOpts?.widthSizing == WireAndroidButtonWidth.FILL_MAX_WIDTH

        Layout(
            content = {
                when (props) {
                    is WireButtonProps -> NativeButtonContent(
                        config = config,
                        props = props,
                        fillMaxWidth = fillMaxWidth,
                        onClick = { viewState.emitPressed() },
                    )
                    is WireTextProps -> NativeTextContent(config, props)
                    is WireIconProps -> NativeIconContent(config, props)
                    is WireDividerProps -> NativeDividerContent(props)
                    is WireSurfaceProps -> NativeSurfaceContent(props)
                    is WireAppBarProps -> NativeAppBarContent(props, viewState::pressItem)
                    is WireDestinationsProps ->
                        NativeDestinationsContent(props, viewState::selectDestination)
                    is WireToolbarProps -> NativeToolbarContent(props, viewState::pressItem)
                    is WireListSectionProps ->
                        NativeListSectionContent(props, viewState::pressItem, viewState::toggleRow)
                    is WireToggleProps -> NativeToggleContent(config, props, viewState::setToggle)
                    is WireChipProps -> NativeChipContent(config, props, viewState::pressItem)
                    is WireIconButtonProps -> NativeIconButtonContent(
                        config, props, { viewState.emitPressed() }, viewState::setIconToggle,
                    )
                    is WireSliderProps -> NativeSliderContent(config, props, viewState::setRange)
                    is WireStepperProps -> NativeStepperContent(config, props, viewState::setStepper)
                    is WirePickerProps -> NativePickerContent(config, props, viewState::selectOption)
                    is WireButtonGroupProps -> NativeButtonGroupContent(
                        config, props, viewState::pressGroupItem, viewState::toggleGroupItem,
                    )
                    is WireMenuProps -> NativeMenuContent(config, props, viewState::pressItem)
                    is WireFabProps -> NativeFabContent(config, props, viewState::pressItem)
                    is WireTextFieldProps -> NativeTextFieldContent(
                        config, props, viewState::setText,
                        { viewState.emit(WireTextSubmittedEvent(it)) }, viewState::setFocused,
                    )
                    is WireDateProps -> NativeDateContent(config, props, viewState::setDates)
                    is WireProgressProps -> NativeProgressContent(config, props)
                    is WireBadgeProps -> NativeBadgeContent(config, props)
                    is WireBannerProps -> NativeBannerContent(config, props, viewState::pressItem)
                    is WireRichTextProps -> NativeRichTextContent(config, props, viewState::pressItem)
                    is WireImageProps -> NativeImageContent(config, props, viewState.images) {
                        viewState.emit(WireImageEvent(it))
                    }
                    is WireCarouselProps ->
                        NativeCarouselContent(config, props, viewState.images, viewState::pressItem)
                    is WireDialogProps -> NativeDialogContent(config, props, viewState::pressItem)
                }
            },
        ) { measurables, constraints ->
            val targetMaxWidth = when {
                maxConstraintPx != null && constraints.hasBoundedWidth ->
                    maxOf(maxConstraintPx, constraints.maxWidth)
                maxConstraintPx != null -> maxConstraintPx
                // Flutter has not sent a bound yet. A component that fills its
                // width cannot be measured without one: Material bars throw.
                config.fillWidth && constraints.hasBoundedWidth -> constraints.maxWidth
                else -> Constraints.Infinity
            }
            val targetMinWidth = if (fillMaxWidth && targetMaxWidth != Constraints.Infinity) {
                targetMaxWidth
            } else {
                0
            }
            val fillHeight = config.fillHeight && constraints.hasBoundedHeight
            val targetMaxHeight = if (fillHeight) {
                constraints.maxHeight
            } else {
                maxHeightConstraintPx ?: Constraints.Infinity
            }

            val measureConstraints = Constraints(
                minWidth = targetMinWidth.coerceAtMost(targetMaxWidth),
                maxWidth = targetMaxWidth,
                minHeight = if (fillHeight) targetMaxHeight else 0,
                maxHeight = targetMaxHeight,
            )

            val placeable = measurables.first().measure(measureConstraints)
            val measuredWidthDp = (placeable.width / density.density).toDouble()
            val measuredHeightDp = (placeable.height / density.density).toDouble()
            viewState.reportMeasuredSize(measuredWidthDp, measuredHeightDp)

            val hostWidth = if (constraints.hasBoundedWidth) constraints.maxWidth else placeable.width
            val hostHeight = if (constraints.hasBoundedHeight) constraints.maxHeight else placeable.height
            layout(hostWidth, hostHeight) {
                if (props is WireFabProps) {
                    // An opening action menu grows up from the button's corner.
                    placeable.placeRelative(hostWidth - placeable.width, hostHeight - placeable.height)
                    return@layout
                }
                // A list grows downwards from the top. Centering it would slide its
                // rows while the view is still the estimated height.
                if (props is WireListSectionProps) {
                    placeable.placeRelative(((hostWidth - placeable.width) / 2).coerceAtLeast(0), 0)
                    return@layout
                }
                // Center when the Flutter parent forces a host larger than the button.
                placeable.placeRelative(
                    ((hostWidth - placeable.width) / 2).coerceAtLeast(0),
                    ((hostHeight - placeable.height) / 2).coerceAtLeast(0),
                )
            }
        }
    }
}

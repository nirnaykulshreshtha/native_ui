package dev.nativeui.native_ui_kit.renderer

import dev.nativeui.native_ui_kit.bridge.*
import dev.nativeui.native_ui_kit.renderer.ProtocolSpec.isValidNonNegative
import dev.nativeui.native_ui_kit.renderer.ProtocolSpec.isValidOptionalNonNegative
import dev.nativeui.native_ui_kit.renderer.ProtocolSpec.isValidOptionalPositive

/** Validates every component; the button's rules live in their own file. */
internal fun validateCatalogProps(props: WireComponentProps): ValidationOutcome = when (props) {
    is WireButtonProps -> validateButtonProps(props)
    is WireTextProps -> check(
        textsValid(props.text) to "text is too long.",
        isValidOptionalPositive(props.fontSize) to "fontSize must be positive.",
        ((props.maxLines ?: 1L) >= 1L) to "maxLines must be >= 1.",
    )
    is WireIconProps -> check(isValidOptionalPositive(props.size) to "icon size must be positive.")
    is WireDividerProps -> check(isValidOptionalPositive(props.thickness) to "thickness must be positive.")
    is WireSurfaceProps -> check(
        isValidOptionalNonNegative(props.cornerRadius) to "cornerRadius must be non-negative.",
        isValidOptionalNonNegative(props.elevation) to "elevation must be non-negative.",
    )
    is WireAppBarProps -> check(
        textsValid(props.title, props.subtitle) to "app bar text is too long.",
        isValidNonNegative(props.topInset) to "topInset must be non-negative.",
        itemsValid(props.actions + listOfNotNull(props.leading)) to "app bar items are invalid.",
    )
    is WireDestinationsProps -> check(
        itemsValid(props.items) to "destinations are invalid.",
        (props.selectedIndex in 0L until props.items.size.toLong()) to "selectedIndex is out of range.",
        isValidNonNegative(props.bottomInset) to "bottomInset must be non-negative.",
    )
    is WireToolbarProps -> check(
        itemsValid(props.items) to "toolbar items are invalid.",
        isValidNonNegative(props.spacing) to "spacing must be non-negative.",
        isValidNonNegative(props.bottomInset) to "bottomInset must be non-negative.",
    )
    is WireListSectionProps -> check(
        (props.rows.size <= ProtocolSpec.MAX_ITEMS) to "a section holds at most ${ProtocolSpec.MAX_ITEMS} rows.",
        (
            textsValid(props.header, props.footer) &&
                props.rows.all { textsValid(it.title, it.subtitle, it.trailingText) }
            ) to "section text is too long.",
    )
    is WireToggleProps -> check(textsValid(props.label) to "label is too long.")
    is WireChipProps -> check(textsValid(props.label) to "label is too long.")
    is WireIconButtonProps -> check(textsValid(props.badge) to "badge is too long.")
    is WireSliderProps -> check(
        isRange(props.min, props.max) to "min must be less than max.",
        (props.steps in 0L..10_000L) to "steps must be 0 to 10000.",
        (
            props.start in props.min..props.max &&
                (props.end?.let { it in props.start..props.max } ?: true)
            ) to "value is out of range.",
    )
    is WireStepperProps -> check(
        textsValid(props.label, props.valueText) to "text is too long.",
        isRange(props.min, props.max) to "min must be less than max.",
        isValidOptionalPositive(props.step) to "step must be positive.",
        (props.value in props.min..props.max) to "value is out of range.",
    )
    is WirePickerProps -> check(
        (itemsValid(props.options) && textsValid(props.label)) to "options are invalid.",
        (props.selectedIndex in -1L until props.options.size.toLong()) to "selectedIndex is out of range.",
    )
    is WireButtonGroupProps -> check(
        itemsValid(props.items) to "items are invalid.",
        props.selected.all { it in 0L until props.items.size.toLong() } to "selected is out of range.",
    )
    is WireMenuProps -> check(
        (props.label != null || props.icon != null) to "a menu needs a label or an icon.",
        (menuItemsValid(props.items) && textsValid(props.label)) to "menu items are invalid.",
    )
    is WireFabProps -> check(
        (menuItemsValid(props.items) && textsValid(props.label)) to "menu items are invalid.",
    )
    is WireTextFieldProps -> check(
        textsValid(
            props.text, props.label, props.placeholder, props.helperText, props.errorText, props.prefix, props.suffix,
        ) to "text is too long.",
        (props.minLines >= 1L && props.maxLines in props.minLines..1000L) to "line limits are invalid.",
        ((props.maxLength ?: 1L) >= 1L) to "maxLength must be >= 1.",
    )
    is WireDateProps -> check(
        textsValid(props.label) to "label is too long.",
        (props.minMs < props.maxMs) to "minMs must be less than maxMs.",
        (props.endMs == null || (props.startMs != null && props.startMs <= props.endMs)) to "range is reversed.",
    )
    is WireProgressProps -> check(
        (props.value?.let { it in 0.0..1.0 } ?: true) to "value must be 0 to 1.",
        isValidOptionalPositive(props.size) to "size must be positive.",
    )
    is WireBadgeProps -> check(textsValid(props.label) to "label is too long.")
    is WireBannerProps -> check(
        textsValid(props.title, props.message, props.actionLabel) to "text is too long.",
    )
    is WireRichTextProps -> check(
        (props.spans.size <= ProtocolSpec.MAX_ITEMS && props.spans.all { textsValid(it.text) }) to "spans are invalid.",
        props.spans.all { isValidOptionalPositive(it.fontSize) } to "fontSize must be positive.",
        ((props.maxLines ?: 1L) >= 1L) to "maxLines must be >= 1.",
    )
    is WireImageProps -> check(
        imageValid(props.source) to "image source is invalid.",
        isValidNonNegative(props.cornerRadius) to "cornerRadius must be non-negative.",
    )
    is WireCarouselProps -> check(
        (props.items.size <= ProtocolSpec.MAX_ITEMS) to "a carousel holds at most ${ProtocolSpec.MAX_ITEMS} items.",
        props.items.all {
            textsValid(it.title, it.subtitle, it.semanticLabel) && (it.image?.let(::imageValid) ?: true)
        } to "carousel items are invalid.",
        (
            isValidOptionalPositive(props.height) && isValidOptionalPositive(props.itemWidth) &&
                listOf(props.spacing, props.cornerRadius, props.contentInset).all(::isValidNonNegative)
            ) to "carousel sizes are invalid.",
    )
    is WireDialogProps -> check(
        textsValid(props.title, props.message) to "text is too long.",
        (props.actions.isNotEmpty() && menuItemsValid(props.actions)) to "actions are invalid.",
    )
}

private fun check(vararg rules: Pair<Boolean, String>): ValidationOutcome =
    rules.firstOrNull { !it.first }
        ?.let { ValidationOutcome.Invalid(WireDiagnosticCode.INVALID_PAYLOAD, it.second) }
        ?: ValidationOutcome.Valid

private fun textsValid(vararg texts: String?): Boolean =
    texts.all { (it?.length ?: 0) <= ProtocolSpec.MAX_TEXT_LENGTH }

private fun itemsValid(items: List<WireItem>): Boolean =
    items.size <= ProtocolSpec.MAX_ITEMS && items.all {
        (it.icon != null || it.label != null) && textsValid(it.label, it.semanticLabel, it.badge)
    }

private fun menuItemsValid(items: List<WireMenuItem>): Boolean =
    items.size <= ProtocolSpec.MAX_ITEMS && items.all { textsValid(it.title, it.subtitle) }

private fun isRange(min: Double, max: Double): Boolean = min.isFinite() && max.isFinite() && min < max

/** Rejects other URL schemes, relative paths, and oversized data. */
internal fun imageValid(source: WireImageSource): Boolean {
    if (source.kind == WireImageKind.MEMORY) {
        return (source.bytes?.size ?: 0) in 1..ProtocolSpec.MAX_IMAGE_BYTES
    }
    val path = source.path
    if (path.isNullOrEmpty() || !textsValid(path)) return false
    val climbs = ".." in path.split('/')
    return when (source.kind) {
        WireImageKind.NETWORK -> path.substringBefore("://", "").lowercase() in setOf("http", "https")
        WireImageKind.FILE -> path.startsWith("/") && !climbs
        else -> !path.startsWith("/") && !climbs
    }
}

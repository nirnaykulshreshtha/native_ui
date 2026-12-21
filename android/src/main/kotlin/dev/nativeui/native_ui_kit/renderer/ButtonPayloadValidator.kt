package dev.nativeui.native_ui_kit.renderer

import dev.nativeui.native_ui_kit.bridge.WireButtonProps
import dev.nativeui.native_ui_kit.bridge.WireDiagnosticCode

internal fun validateButtonProps(props: WireButtonProps): ValidationOutcome {
    if (props.label == null && props.icon == null) {
        return ValidationOutcome.Invalid(
            WireDiagnosticCode.INVALID_PAYLOAD,
            "Button requires either label or icon.",
        )
    }
    val label = props.label
    if (label != null && label.length > ProtocolSpec.MAX_TEXT_LENGTH) {
        return ValidationOutcome.Invalid(
            WireDiagnosticCode.INVALID_PAYLOAD,
            "label exceeds max length ($ProtocolSpec.MAX_TEXT_LENGTH).",
        )
    }
    val android = props.androidOptions
    if (android != null) {
        if (!ProtocolSpec.isValidOptionalNonNegative(android.cornerRadius) ||
            !ProtocolSpec.isValidOptionalNonNegative(android.pressedCornerRadius) ||
            !ProtocolSpec.isValidOptionalNonNegative(android.iconSpacing) ||
            !ProtocolSpec.isValidOptionalPositive(android.iconSize) ||
            !ProtocolSpec.isValidOptionalPositive(android.fontSize)
        ) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.INVALID_PAYLOAD,
                "Android numeric button options out of valid range.",
            )
        }
        val maxLines = android.maxLines
        if (maxLines != null && maxLines < 1L) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.INVALID_PAYLOAD,
                "androidOptions.maxLines must be >= 1.",
            )
        }
        val border = android.border
        if (border != null && (!border.width.isFinite() || border.width < 0.0)) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.INVALID_PAYLOAD,
                "androidOptions.border.width must be non-negative and finite.",
            )
        }
        val elev = android.elevation
        if (elev != null && (
                !ProtocolSpec.isValidOptionalNonNegative(elev.defaultElevation) ||
                    !ProtocolSpec.isValidOptionalNonNegative(elev.pressedElevation) ||
                    !ProtocolSpec.isValidOptionalNonNegative(elev.focusedElevation) ||
                    !ProtocolSpec.isValidOptionalNonNegative(elev.hoveredElevation) ||
                    !ProtocolSpec.isValidOptionalNonNegative(elev.disabledElevation)
                )
        ) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.INVALID_PAYLOAD,
                "androidOptions.elevation values must be non-negative.",
            )
        }
        val padding = android.contentPadding
        if (padding != null && (
                !ProtocolSpec.isValidNonNegative(padding.start) ||
                    !ProtocolSpec.isValidNonNegative(padding.top) ||
                    !ProtocolSpec.isValidNonNegative(padding.end) ||
                    !ProtocolSpec.isValidNonNegative(padding.bottom)
                )
        ) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.INVALID_PAYLOAD,
                "androidOptions.contentPadding edges must be non-negative.",
            )
        }
    }

    return ValidationOutcome.Valid
}

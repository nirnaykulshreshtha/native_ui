package dev.nativeui.native_ui_kit.renderer

import dev.nativeui.native_ui_kit.bridge.WireButtonProps
import dev.nativeui.native_ui_kit.bridge.WireDiagnosticCode
import dev.nativeui.native_ui_kit.bridge.WireViewConfig

internal sealed class ValidationOutcome {
    data object Valid : ValidationOutcome()
    data class Invalid(
        val code: WireDiagnosticCode,
        val message: String,
    ) : ValidationOutcome()
}

internal object ProtocolSpec {
    const val PROTOCOL_MAJOR = 2L
    const val PROTOCOL_MINOR = 0L
    const val COMP_BUTTON = "native.button"
    const val MAX_VIEW_ID_LENGTH = 128
    const val MAX_TEXT_LENGTH = 16384

    const val MAX_ITEMS = 200
    const val MAX_IMAGE_BYTES = 2 * 1024 * 1024

    val SUPPORTED_COMPONENTS = listOf(
        COMP_BUTTON,
        "native.text",
        "native.icon",
        "native.divider",
        "native.surface",
        "native.app_bar",
        "native.destinations",
        "native.toolbar",
        "native.list_section",
        "native.toggle",
        "native.chip",
        "native.icon_button",
        "native.slider",
        "native.stepper",
        "native.picker",
        "native.button_group",
        "native.menu",
        "native.fab",
        "native.text_field",
        "native.date_picker",
        "native.progress",
        "native.badge",
        "native.banner",
        "native.rich_text",
        "native.image",
        "native.carousel",
        "native.dialog",
    )
    val SUPPORTED_FEATURES = listOf(
        "material3",
        "material3_expressive",
        "dynamic_color",
    )

    fun validateViewConfig(config: WireViewConfig): ValidationOutcome {
        if (config.protocolMajor != PROTOCOL_MAJOR) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.UNSUPPORTED_PROTOCOL,
                "Expected protocol major $PROTOCOL_MAJOR, got ${config.protocolMajor}.",
            )
        }
        if (config.viewId.isBlank() || config.viewId.length > MAX_VIEW_ID_LENGTH) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.INVALID_PAYLOAD,
                "viewId must be non-empty and <= $MAX_VIEW_ID_LENGTH chars.",
            )
        }
        if (config.generation < 1L || config.revision < 1L) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.INVALID_PAYLOAD,
                "generation and revision must be >= 1.",
            )
        }
        if ((config.semanticLabel?.length ?: 0) > MAX_TEXT_LENGTH ||
            (config.semanticHint?.length ?: 0) > MAX_TEXT_LENGTH
        ) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.INVALID_PAYLOAD,
                "semantic metadata exceeds max length ($MAX_TEXT_LENGTH).",
            )
        }
        if (!config.theme.fontScale.isFinite() || config.theme.fontScale <= 0.0) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.INVALID_PAYLOAD,
                "theme.fontScale must be positive and finite.",
            )
        }
        if (!isValidOptionalPositive(config.maxConstraintWidth) ||
            !isValidOptionalPositive(config.maxConstraintHeight)
        ) {
            return ValidationOutcome.Invalid(
                WireDiagnosticCode.INVALID_PAYLOAD,
                "Constraint bounds must be finite and positive when present.",
            )
        }

        return when (val props = config.props) {
            is WireButtonProps -> validateButtonProps(props)
            else -> validateCatalogProps(props)
        }
    }

    fun isValidNonNegative(value: Double): Boolean = value.isFinite() && value >= 0.0
    fun isValidOptionalNonNegative(value: Double?): Boolean =
        value == null || (value.isFinite() && value >= 0.0)
    fun isValidOptionalPositive(value: Double?): Boolean =
        value == null || (value.isFinite() && value > 0.0)
}

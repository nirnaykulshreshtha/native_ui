import Foundation

enum ValidationOutcome {
  case valid
  case invalid(code: WireDiagnosticCode, message: String)
}

enum ProtocolSpec {
  static let protocolMajor: Int64 = 2
  static let protocolMinor: Int64 = 0
  static let compButton = "native.button"
  static let maxViewIdLength = 128
  static let maxTextLength = 16384

  static let maxItems = 200
  static let maxImageBytes = 2 * 1024 * 1024

  static let supportedComponents: [String] = [
    compButton, "native.text", "native.icon", "native.divider", "native.surface",
    "native.app_bar", "native.destinations", "native.toolbar", "native.list_section",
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
  ]

  static var supportsLiquidGlass: Bool {
    if #available(iOS 26.0, *) {
      return true
    } else {
      return false
    }
  }

  static var supportsLiquidGlassStyleInit: Bool {
    if #available(iOS 26.1, *) {
      return true
    } else {
      return false
    }
  }

  static var supportedFeatures: [String] {
    var features: [String] = []
    if supportsLiquidGlass {
      features.append("liquid_glass")
    }
    if supportsLiquidGlassStyleInit {
      features.append("liquid_glass_style_init")
    }
    return features
  }

  static func validateViewConfig(_ config: WireViewConfig) -> ValidationOutcome {
    if config.protocolMajor != protocolMajor {
      return .invalid(
        code: .unsupportedProtocol,
        message: "Expected protocol major \(protocolMajor), got \(config.protocolMajor)."
      )
    }
    if config.viewId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
      config.viewId.count > maxViewIdLength
    {
      return .invalid(
        code: .invalidPayload,
        message: "viewId must be non-empty and <= \(maxViewIdLength) chars."
      )
    }
    if config.generation < 1 || config.revision < 1 {
      return .invalid(
        code: .invalidPayload,
        message: "generation and revision must be >= 1."
      )
    }
    if (config.semanticLabel?.count ?? 0) > maxTextLength ||
      (config.semanticHint?.count ?? 0) > maxTextLength
    {
      return .invalid(
        code: .invalidPayload,
        message: "semantic metadata exceeds max length (\(maxTextLength))."
      )
    }
    if !config.theme.fontScale.isFinite || config.theme.fontScale <= 0 {
      return .invalid(
        code: .invalidPayload,
        message: "theme.fontScale must be positive and finite."
      )
    }
    if !isValidOptionalPositive(config.maxConstraintWidth) ||
      !isValidOptionalPositive(config.maxConstraintHeight)
    {
      return .invalid(
        code: .invalidPayload,
        message: "Constraint bounds must be finite and positive when present."
      )
    }

    if let button = config.props as? WireButtonProps {
      return validateButtonProps(button)
    }
    return validateCatalogProps(config.props)
  }

  static func isValidNonNegative(_ value: Double) -> Bool {
    value.isFinite && value >= 0
  }

  static func isValidOptionalNonNegative(_ value: Double?) -> Bool {
    guard let value else { return true }
    return value.isFinite && value >= 0
  }

  static func isValidOptionalPositive(_ value: Double?) -> Bool {
    guard let value else { return true }
    return value.isFinite && value > 0
  }
}

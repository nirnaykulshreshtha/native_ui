import Foundation

extension ProtocolSpec {
  static func validateButtonProps(_ props: WireButtonProps) -> ValidationOutcome {
    if props.label == nil && props.icon == nil {
      return .invalid(
        code: .invalidPayload,
        message: "Button requires either label or icon."
      )
    }
    if let label = props.label, label.count > maxTextLength {
      return .invalid(
        code: .invalidPayload,
        message: "label exceeds max length (\(maxTextLength))."
      )
    }
    if let ios = props.iosOptions {
      if !isValidOptionalNonNegative(ios.cornerRadius) ||
        !isValidOptionalPositive(ios.fontSize) ||
        !isValidOptionalPositive(ios.iconSize)
      {
        return .invalid(
          code: .invalidPayload,
          message: "iOS numeric button options out of valid range."
        )
      }
      if let maxLines = ios.maxLines, maxLines < 1 {
        return .invalid(
          code: .invalidPayload,
          message: "iosOptions.maxLines must be >= 1."
        )
      }
      if let padding = ios.contentPadding {
        if !isValidNonNegative(padding.start) ||
          !isValidNonNegative(padding.top) ||
          !isValidNonNegative(padding.end) ||
          !isValidNonNegative(padding.bottom)
        {
          return .invalid(
            code: .invalidPayload,
            message: "iosOptions.contentPadding edges must be non-negative."
          )
        }
      }
    }

    return .valid
  }
}

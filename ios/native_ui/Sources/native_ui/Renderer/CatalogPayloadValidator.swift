import Foundation

extension ProtocolSpec {
  /// Validates every component except the button, which has its own file.
  static func validateCatalogProps(_ props: WireComponentProps) -> ValidationOutcome {
    switch props {
    case let p as WireTextProps:
      return check(
        (areValid([p.text]), "text is too long."),
        (isValidOptionalPositive(p.fontSize), "fontSize must be positive."),
        (p.maxLines.map { $0 >= 1 } ?? true, "maxLines must be >= 1.")
      )
    case let p as WireIconProps:
      return check((isValidOptionalPositive(p.size), "icon size must be positive."))
    case let p as WireDividerProps:
      return check((isValidOptionalPositive(p.thickness), "thickness must be positive."))
    case let p as WireSurfaceProps:
      return check(
        (isValidOptionalNonNegative(p.cornerRadius), "cornerRadius must be non-negative."),
        (isValidOptionalNonNegative(p.elevation), "elevation must be non-negative.")
      )
    case let p as WireAppBarProps:
      return check(
        (areValid([p.title, p.subtitle]), "app bar text is too long."),
        (isValidNonNegative(p.topInset), "topInset must be non-negative."),
        (areValid(p.actions + [p.leading].compactMap { $0 }), "app bar items are invalid.")
      )
    case let p as WireDestinationsProps:
      return check(
        (areValid(p.items), "destinations are invalid."),
        (
          p.selectedIndex >= 0 && p.selectedIndex < Int64(p.items.count),
          "selectedIndex is out of range."
        ),
        (isValidNonNegative(p.bottomInset), "bottomInset must be non-negative.")
      )
    case let p as WireToolbarProps:
      return check(
        (areValid(p.items), "toolbar items are invalid."),
        (isValidNonNegative(p.spacing), "spacing must be non-negative."),
        (isValidNonNegative(p.bottomInset), "bottomInset must be non-negative.")
      )
    case let p as WireListSectionProps:
      return check(
        (p.rows.count <= maxItems, "a section holds at most \(maxItems) rows."),
        (
          areValid([p.header, p.footer])
            && p.rows.allSatisfy { areValid([$0.title, $0.subtitle, $0.trailingText]) },
          "section text is too long."
        )
      )
    case let p as WireToggleProps:
      return check((areValid([p.label]), "label is too long."))
    case let p as WireChipProps:
      return check((areValid([p.label]), "label is too long."))
    case let p as WireIconButtonProps:
      return check((areValid([p.badge]), "badge is too long."))
    case let p as WireSliderProps:
      return check(
        (isRange(p.min, p.max), "min must be less than max."),
        ((0...10_000).contains(p.steps), "steps must be 0 to 10000."),
        (
          p.start >= p.min && p.start <= p.max && (p.end.map { $0 >= p.start && $0 <= p.max } ?? true),
          "value is out of range."
        )
      )
    case let p as WireStepperProps:
      return check(
        (areValid([p.label, p.valueText]), "text is too long."),
        (isRange(p.min, p.max), "min must be less than max."),
        (isValidOptionalPositive(p.step), "step must be positive."),
        (p.value >= p.min && p.value <= p.max, "value is out of range.")
      )
    case let p as WirePickerProps:
      return check(
        (areValid(p.options) && areValid([p.label]), "options are invalid."),
        (
          p.selectedIndex >= -1 && p.selectedIndex < Int64(p.options.count),
          "selectedIndex is out of range."
        )
      )
    case let p as WireButtonGroupProps:
      return check(
        (areValid(p.items), "items are invalid."),
        (
          p.selected.allSatisfy { $0 >= 0 && $0 < Int64(p.items.count) },
          "selected is out of range."
        )
      )
    case let p as WireMenuProps:
      return check(
        (p.label != nil || p.icon != nil, "a menu needs a label or an icon."),
        (areValid(p.items) && areValid([p.label]), "menu items are invalid.")
      )
    case let p as WireFabProps:
      return check((areValid(p.items) && areValid([p.label]), "menu items are invalid."))
    case let p as WireTextFieldProps:
      return check(
        (
          areValid([
            p.text, p.label, p.placeholder, p.helperText, p.errorText, p.prefix, p.suffix,
          ]), "text is too long."
        ),
        (p.minLines >= 1 && p.maxLines >= p.minLines, "line limits are invalid."),
        (p.maxLength.map { $0 >= 1 } ?? true, "maxLength must be >= 1.")
      )
    case let p as WireDateProps:
      return check(
        (areValid([p.label]), "label is too long."),
        (p.minMs < p.maxMs, "minMs must be less than maxMs."),
        (p.endMs == nil || p.startMs.map { $0 <= p.endMs! } ?? false, "range is reversed.")
      )
    case let p as WireProgressProps:
      return check(
        (p.value.map { (0...1).contains($0) } ?? true, "value must be 0 to 1."),
        (isValidOptionalPositive(p.size), "size must be positive.")
      )
    case let p as WireBadgeProps:
      return check((areValid([p.label]), "label is too long."))
    case let p as WireBannerProps:
      return check((areValid([p.title, p.message, p.actionLabel]), "text is too long."))
    case let p as WireRichTextProps:
      return check(
        (p.spans.count <= maxItems && areValid(p.spans.map(\.text)), "spans are invalid."),
        (p.spans.allSatisfy { isValidOptionalPositive($0.fontSize) }, "fontSize must be positive."),
        (p.maxLines.map { $0 >= 1 } ?? true, "maxLines must be >= 1.")
      )
    case let p as WireImageProps:
      return check(
        (isValid(p.source), "image source is invalid."),
        (isValidNonNegative(p.cornerRadius), "cornerRadius must be non-negative.")
      )
    case let p as WireCarouselProps:
      return check(
        (p.items.count <= maxItems, "a carousel holds at most \(maxItems) items."),
        (
          p.items.allSatisfy {
            areValid([$0.title, $0.subtitle, $0.semanticLabel]) && ($0.image.map(isValid) ?? true)
          }, "carousel items are invalid."
        ),
        (
          isValidOptionalPositive(p.height) && isValidOptionalPositive(p.itemWidth)
            && [p.spacing, p.cornerRadius, p.contentInset].allSatisfy(isValidNonNegative),
          "carousel sizes are invalid."
        )
      )
    case let p as WireDialogProps:
      return check(
        (areValid([p.title, p.message]), "text is too long."),
        (!p.actions.isEmpty && areValid(p.actions), "actions are invalid.")
      )
    default:
      return .invalid(
        code: .unsupportedCapability,
        message: "No renderer for \(type(of: props))."
      )
    }
  }

  private static func check(_ rules: (Bool, String)...) -> ValidationOutcome {
    for (passes, message) in rules where !passes {
      return .invalid(code: .invalidPayload, message: message)
    }
    return .valid
  }

  private static func areValid(_ texts: [String?]) -> Bool {
    texts.allSatisfy { ($0?.count ?? 0) <= maxTextLength }
  }

  private static func areValid(_ items: [WireItem]) -> Bool {
    items.count <= maxItems
      && items.allSatisfy {
        ($0.icon != nil || $0.label != nil) && areValid([$0.label, $0.semanticLabel, $0.badge])
      }
  }

  private static func areValid(_ items: [WireMenuItem]) -> Bool {
    items.count <= maxItems && items.allSatisfy { areValid([$0.title, $0.subtitle]) }
  }

  private static func isRange(_ min: Double, _ max: Double) -> Bool {
    min.isFinite && max.isFinite && min < max
  }

  /// Rejects other URL schemes, relative paths, and oversized data.
  static func isValid(_ source: WireImageSource) -> Bool {
    if source.kind == .memory {
      return (1...maxImageBytes).contains(source.bytes?.data.count ?? 0)
    }
    guard let path = source.path, !path.isEmpty, path.count <= maxTextLength else { return false }
    switch source.kind {
    case .network:
      let scheme = URL(string: path)?.scheme?.lowercased()
      return scheme == "https" || scheme == "http"
    case .file:
      return path.hasPrefix("/") && !path.split(separator: "/").contains("..")
    default:
      return !path.hasPrefix("/") && !path.split(separator: "/").contains("..")
    }
  }
}

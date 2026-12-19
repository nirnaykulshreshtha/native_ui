import SwiftUI
import UIKit

extension NativeViewState {
  /// Emits a press unless the button is loading.
  func emitPressed() {
    guard let props = config?.props as? WireButtonProps, !props.loading else { return }
    emit(WirePressedEvent())
  }
}

struct NativeButtonView: View {
  let config: WireViewConfig
  let props: WireButtonProps
  let reduceMotion: Bool
  let onPressed: () -> Void

  var body: some View {
    let iosOpts = props.iosOptions
    let resolvedStyle = resolveStyle(variant: props.variant, iosStyle: iosOpts?.style)
    let effectiveEnabled = config.enabled && !props.loading
    let buttonTint = (iosOpts?.tintArgb ?? props.tintColorArgb).map(colorFromArgb)
    let glassConfig = iosOpts?.glass ?? config.theme.iosGlass
    let borderShape = iosOpts?.borderShape ?? .automatic
    let disableAnim = reduceMotion || (iosOpts?.disableAnimations ?? false)

    let buttonView = makeButton(role: iosOpts?.role)
      .modifier(
        NativeButtonStyleModifier(
          style: resolvedStyle,
          glassConfig: glassConfig,
          fallbackTintArgb: iosOpts?.tintArgb ?? props.tintColorArgb,
          borderShape: borderShape,
          cornerRadius: iosOpts?.cornerRadius,
          isEnabled: effectiveEnabled
        )
      )
      .modifier(
        NativeButtonBorderShapeModifier(
          shape: borderShape,
          cornerRadius: iosOpts?.cornerRadius
        )
      )
      .modifier(NativeControlSizeModifier(size: iosOpts?.controlSize))
      .modifier(NativeButtonSizingModifier(sizing: iosOpts?.sizing))
      .modifier(NativeButtonRepeatBehaviorModifier(behavior: iosOpts?.repeatBehavior))
      .modifier(OptionalTintModifier(color: buttonTint))
      .disabled(!effectiveEnabled)
      .transaction { tx in
        if disableAnim {
          tx.animation = nil
        }
      }
      .modifier(AccessibilityButtonModifier(config: config))
      .modifier(MinimumTouchTargetModifier(onTap: onPressed))

    buttonView
  }

  @ViewBuilder
  private func makeButton(role: WireIosButtonRole?) -> some View {
    if #available(iOS 26.0, *) {
      let mappedRole: ButtonRole? = switch role {
      case .none, .standard: nil
      case .destructive: .destructive
      case .cancel: .cancel
      case .confirm: .confirm
      case .close: .close
      }
      Button(role: mappedRole, action: onPressed) {
        labelContent
      }
    } else {
      let mappedRole: ButtonRole? = switch role {
      case .none, .standard, .confirm, .close: nil
      case .destructive: .destructive
      case .cancel: .cancel
      }
      Button(role: mappedRole, action: onPressed) {
        labelContent
      }
    }
  }

  @ViewBuilder
  private var labelContent: some View {
    let iosOpts = props.iosOptions
    let hasLabel = !(props.label?.isEmpty ?? true)
    let isFlexible = iosOpts?.sizing == .flexible
    let customFg = iosOpts?.foregroundColorArgb.map(colorFromArgb)
    let padding = iosOpts?.contentPadding.map {
      EdgeInsets(
        top: CGFloat($0.top),
        leading: CGFloat($0.start),
        bottom: CGFloat($0.bottom),
        trailing: CGFloat($0.end)
      )
    }

    let inner = HStack(spacing: 6) {
      if props.loading {
        ProgressView()
          .controlSize(.small)
      } else if let icon = props.icon, props.iconPosition == .leading {
        iconView(icon: icon, iosOpts: iosOpts)
      }

      if hasLabel, let labelText = props.label {
        Text(labelText)
          .font(resolveFont(iosOpts: iosOpts))
          .lineLimit(iosOpts?.maxLines.map { Int($0) })
      }

      if !props.loading, let icon = props.icon, props.iconPosition == .trailing {
        iconView(icon: icon, iosOpts: iosOpts)
      }
    }
    .modifier(OptionalForegroundStyleModifier(color: customFg))
    .modifier(OptionalEdgeInsetsModifier(insets: padding))
    .modifier(CustomGlassDefaultPaddingModifier(
      needsPadding: iosOpts?.style == .customGlass && padding == nil
    ))

    if isFlexible {
      inner.frame(maxWidth: .infinity)
    } else {
      inner
    }
  }

  @ViewBuilder
  private func iconView(icon: WireIconToken, iosOpts: WireIosButtonOptions?) -> some View {
    let base = Image(systemName: sfSymbolName(for: icon))
      .modifier(NativeSymbolRenderingModeModifier(mode: iosOpts?.symbolRenderingMode))
    if let size = iosOpts?.iconSize {
      base.font(.system(size: CGFloat(size)))
    } else {
      base
    }
  }

  private func resolveStyle(
    variant: WireButtonVariant,
    iosStyle: WireIosButtonStyle?
  ) -> WireIosButtonStyle {
    if let iosStyle {
      return iosStyle
    }
    switch variant {
    case .automatic: return .automatic
    case .filled: return .borderedProminent
    case .tonal, .elevated, .outlined: return .bordered
    case .text: return .borderless
    case .glass: return .glass
    case .glassProminent: return .glassProminent
    }
  }

  private func resolveFont(iosOpts: WireIosButtonOptions?) -> Font? {
    let size = iosOpts?.fontSize.map { CGFloat($0) }
    let weight = iosOpts?.fontWeight.map(mapFontWeight)
    if let size, let weight {
      return .system(size: size, weight: weight)
    }
    if let size {
      return .system(size: size)
    }
    if let weight {
      return .body.weight(weight)
    }
    return nil
  }
}

/// Guarantees the 44pt iOS minimum touch target without enlarging the visible
/// button. Taps landing in the transparent margin trigger the same action;
/// `NativeViewState.emitPressed` rejects them while disabled or loading.
private struct MinimumTouchTargetModifier: ViewModifier {
  static let minimumSide: CGFloat = 44

  let onTap: () -> Void

  func body(content: Content) -> some View {
    content
      .frame(minWidth: Self.minimumSide, minHeight: Self.minimumSide)
      .background(
        Color.clear
          .contentShape(Rectangle())
          .onTapGesture(perform: onTap)
          .accessibilityHidden(true)
      )
  }
}

private struct CustomGlassDefaultPaddingModifier: ViewModifier {
  let needsPadding: Bool

  @ViewBuilder
  func body(content: Content) -> some View {
    if needsPadding {
      content.padding(.horizontal, 16).padding(.vertical, 10)
    } else {
      content
    }
  }
}

private struct OptionalEdgeInsetsModifier: ViewModifier {
  let insets: EdgeInsets?

  @ViewBuilder
  func body(content: Content) -> some View {
    if let insets {
      content.padding(insets)
    } else {
      content
    }
  }
}

private struct OptionalForegroundStyleModifier: ViewModifier {
  let color: Color?

  @ViewBuilder
  func body(content: Content) -> some View {
    if let color {
      content.foregroundStyle(color)
    } else {
      content
    }
  }
}

private struct AccessibilityButtonModifier: ViewModifier {
  let config: WireViewConfig

  @ViewBuilder
  func body(content: Content) -> some View {
    content
      .modifier(OptionalAccessibilityLabelModifier(label: config.semanticLabel))
      .modifier(OptionalAccessibilityHintModifier(hint: config.semanticHint))
      .modifier(OptionalAccessibilityIdentifierModifier(identifier: config.testId))
  }
}

private struct OptionalAccessibilityLabelModifier: ViewModifier {
  let label: String?
  @ViewBuilder func body(content: Content) -> some View {
    if let label { content.accessibilityLabel(label) } else { content }
  }
}

private struct OptionalAccessibilityHintModifier: ViewModifier {
  let hint: String?
  @ViewBuilder func body(content: Content) -> some View {
    if let hint { content.accessibilityHint(hint) } else { content }
  }
}

private struct OptionalAccessibilityIdentifierModifier: ViewModifier {
  let identifier: String?
  @ViewBuilder func body(content: Content) -> some View {
    if let identifier { content.accessibilityIdentifier(identifier) } else { content }
  }
}

func sfSymbolName(for token: WireIconToken) -> String {
  switch token {
  case .add: return "plus"
  case .arrowForward: return "arrow.forward"
  case .arrowBack: return "arrow.backward"
  case .check: return "checkmark"
  case .close: return "xmark"
  case .delete: return "trash"
  case .edit: return "pencil"
  case .favorite: return "heart.fill"
  case .home: return "house.fill"
  case .info: return "info.circle"
  case .mail: return "envelope"
  case .menu: return "line.3.horizontal"
  case .moreVert: return "ellipsis"
  case .notifications: return "bell"
  case .person: return "person"
  case .play: return "play.fill"
  case .refresh: return "arrow.clockwise"
  case .search: return "magnifyingglass"
  case .settings: return "gearshape"
  case .share: return "square.and.arrow.up"
  case .star: return "star.fill"
  case .warning: return "exclamationmark.triangle"
  case .chevronBack: return "chevron.backward"
  case .chevronForward: return "chevron.forward"
  case .chevronUp: return "chevron.up"
  case .chevronDown: return "chevron.down"
  case .addCircle: return "plus.circle"
  case .checkCircle: return "checkmark.circle"
  case .account: return "person.crop.circle"
  case .calendar: return "calendar"
  case .phone: return "phone"
  case .lock: return "lock"
  case .location: return "mappin.and.ellipse"
  case .send: return "paperplane"
  case .cart: return "cart"
  case .like: return "hand.thumbsup"
  case .list: return "list.bullet"
  case .logout: return "rectangle.portrait.and.arrow.right"
  case .tools: return "wrench"
  case .face: return "face.smiling"
  case .favoriteOutline: return "heart"
  }
}

func mapFontWeight(_ weight: WireFontWeight) -> Font.Weight {
  switch weight {
  case .ultraLight: return .ultraLight
  case .thin: return .thin
  case .light: return .light
  case .regular: return .regular
  case .medium: return .medium
  case .semibold: return .semibold
  case .bold: return .bold
  case .heavy: return .heavy
  case .black: return .black
  }
}

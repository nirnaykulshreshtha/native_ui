import SwiftUI
import UIKit

func colorFromArgb(_ argb: Int64) -> Color {
  let value = UInt32(truncatingIfNeeded: argb)
  let a = Double((value >> 24) & 0xFF) / 255.0
  let r = Double((value >> 16) & 0xFF) / 255.0
  let g = Double((value >> 8) & 0xFF) / 255.0
  let b = Double(value & 0xFF) / 255.0
  return Color(.sRGB, red: r, green: g, blue: b, opacity: a)
}

@available(iOS 26.0, *)
func resolveLiquidGlass(
  config: WireLiquidGlassConfig?,
  fallbackTintArgb: Int64?,
  interactiveDefault: Bool = true
) -> Glass {
  let variant = config?.variant ?? .regular
  var glass: Glass = switch variant {
  case .regular: .regular
  case .clear: .clear
  case .identity: .identity
  }
  if let tintArgb = config?.tintArgb ?? fallbackTintArgb {
    glass = glass.tint(colorFromArgb(tintArgb))
  }
  let interactive = config?.interactive ?? interactiveDefault
  return glass.interactive(interactive)
}

struct NativeButtonStyleModifier: ViewModifier {
  let style: WireIosButtonStyle
  let glassConfig: WireLiquidGlassConfig?
  let fallbackTintArgb: Int64?
  let borderShape: WireIosButtonBorderShape
  let cornerRadius: Double?
  let isEnabled: Bool

  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  @ViewBuilder
  func body(content: Content) -> some View {
    switch style {
    case .automatic:
      content.buttonStyle(.automatic)
    case .plain:
      content.buttonStyle(.plain)
    case .borderless:
      content.buttonStyle(.borderless)
    case .bordered:
      content.buttonStyle(.bordered)
    case .borderedProminent:
      content.buttonStyle(.borderedProminent)
    case .glass:
      if #available(iOS 26.1, *), glassConfig != nil {
        let glass = resolveLiquidGlass(
          config: glassConfig,
          fallbackTintArgb: fallbackTintArgb
        )
        content.buttonStyle(.glass(glass))
      } else if #available(iOS 26.0, *) {
        content.buttonStyle(.glass)
      } else {
        content.buttonStyle(.bordered)
      }
    case .glassProminent:
      if #available(iOS 26.0, *) {
        content.buttonStyle(.glassProminent)
      } else {
        content.buttonStyle(.borderedProminent)
      }
    case .customGlass:
      content
        .buttonStyle(.plain)
        .modifier(
          CustomGlassSurfaceModifier(
            glassConfig: glassConfig,
            fallbackTintArgb: fallbackTintArgb,
            borderShape: borderShape,
            cornerRadius: cornerRadius,
            reduceTransparency: reduceTransparency,
            isEnabled: isEnabled
          )
        )
    }
  }
}

private struct CustomGlassSurfaceModifier: ViewModifier {
  let glassConfig: WireLiquidGlassConfig?
  let fallbackTintArgb: Int64?
  let borderShape: WireIosButtonBorderShape
  let cornerRadius: Double?
  let reduceTransparency: Bool
  let isEnabled: Bool

  @ViewBuilder
  func body(content: Content) -> some View {
    let resolvedRadius = CGFloat(cornerRadius ?? 14.0)
    if #available(iOS 26.0, *), !reduceTransparency {
      let glass = resolveLiquidGlass(
        config: glassConfig,
        fallbackTintArgb: fallbackTintArgb,
        interactiveDefault: isEnabled
      )
      switch borderShape {
      case .circle:
        content.glassEffect(glass, in: Circle())
      case .roundedRectangle:
        content.glassEffect(glass, in: .rect(cornerRadius: resolvedRadius))
      case .automatic, .capsule:
        content.glassEffect(glass, in: Capsule())
      }
    } else {
      let tint = (glassConfig?.tintArgb ?? fallbackTintArgb).map(colorFromArgb)
      let bgFill: AnyShapeStyle = if reduceTransparency {
        AnyShapeStyle(tint?.opacity(0.22) ?? Color(uiColor: .secondarySystemFill))
      } else {
        AnyShapeStyle(.ultraThinMaterial)
      }
      switch borderShape {
      case .circle:
        content
          .background(bgFill, in: Circle())
          .overlay {
            if let tint {
              Circle().stroke(tint.opacity(0.35), lineWidth: 1)
            }
          }
      case .roundedRectangle:
        content
          .background(
            bgFill,
            in: RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous)
          )
          .overlay {
            if let tint {
              RoundedRectangle(cornerRadius: resolvedRadius, style: .continuous)
                .stroke(tint.opacity(0.35), lineWidth: 1)
            }
          }
      case .automatic, .capsule:
        content
          .background(bgFill, in: Capsule())
          .overlay {
            if let tint {
              Capsule().stroke(tint.opacity(0.35), lineWidth: 1)
            }
          }
      }
    }
  }
}

struct NativeButtonBorderShapeModifier: ViewModifier {
  let shape: WireIosButtonBorderShape
  let cornerRadius: Double?

  @ViewBuilder
  func body(content: Content) -> some View {
    switch shape {
    case .automatic:
      content.buttonBorderShape(.automatic)
    case .capsule:
      content.buttonBorderShape(.capsule)
    case .circle:
      if #available(iOS 17.0, *) {
        content.buttonBorderShape(.circle)
      } else {
        content.buttonBorderShape(.capsule)
      }
    case .roundedRectangle:
      if let cornerRadius {
        content.buttonBorderShape(.roundedRectangle(radius: CGFloat(cornerRadius)))
      } else {
        content.buttonBorderShape(.roundedRectangle)
      }
    }
  }
}

struct NativeControlSizeModifier: ViewModifier {
  let size: WireIosControlSize?

  @ViewBuilder
  func body(content: Content) -> some View {
    switch size {
    case .none:
      content
    case .mini:
      content.controlSize(.mini)
    case .small:
      content.controlSize(.small)
    case .regular:
      content.controlSize(.regular)
    case .large:
      content.controlSize(.large)
    case .extraLarge:
      if #available(iOS 17.0, *) {
        content.controlSize(.extraLarge)
      } else {
        content.controlSize(.large)
      }
    }
  }
}

struct NativeButtonSizingModifier: ViewModifier {
  let sizing: WireIosButtonSizing?

  @ViewBuilder
  func body(content: Content) -> some View {
    if #available(iOS 26.0, *) {
      switch sizing {
      case .none, .automatic:
        content.buttonSizing(.automatic)
      case .fitted:
        content.buttonSizing(.fitted)
      case .flexible:
        content.buttonSizing(.flexible)
      }
    } else if sizing == .flexible {
      content.frame(maxWidth: .infinity)
    } else {
      content
    }
  }
}

struct NativeButtonRepeatBehaviorModifier: ViewModifier {
  let behavior: WireIosButtonRepeatBehavior?

  @ViewBuilder
  func body(content: Content) -> some View {
    if #available(iOS 17.0, *) {
      switch behavior {
      case .none, .automatic:
        content.buttonRepeatBehavior(.automatic)
      case .enabled:
        content.buttonRepeatBehavior(.enabled)
      case .disabled:
        content.buttonRepeatBehavior(.disabled)
      }
    } else {
      content
    }
  }
}

struct NativeSymbolRenderingModeModifier: ViewModifier {
  let mode: WireSfSymbolRenderingMode?

  @ViewBuilder
  func body(content: Content) -> some View {
    switch mode {
    case .none:
      content
    case .monochrome:
      content.symbolRenderingMode(.monochrome)
    case .hierarchical:
      content.symbolRenderingMode(.hierarchical)
    case .palette:
      content.symbolRenderingMode(.palette)
    case .multicolor:
      content.symbolRenderingMode(.multicolor)
    }
  }
}

struct OptionalTintModifier: ViewModifier {
  let color: Color?

  @ViewBuilder
  func body(content: Content) -> some View {
    if let color {
      content.tint(color)
    } else {
      content
    }
  }
}

struct OptionalColorSchemeModifier: ViewModifier {
  let colorScheme: ColorScheme?

  @ViewBuilder
  func body(content: Content) -> some View {
    if let colorScheme {
      content.environment(\.colorScheme, colorScheme)
    } else {
      content
    }
  }
}

struct OptionalLocaleModifier: ViewModifier {
  let localeTag: String?

  @ViewBuilder
  func body(content: Content) -> some View {
    if let localeTag, !localeTag.isEmpty {
      content.environment(\.locale, Locale(identifier: localeTag))
    } else {
      content
    }
  }
}

struct OptionalDynamicTypeModifier: ViewModifier {
  let fontScale: Double?

  @ViewBuilder
  func body(content: Content) -> some View {
    if let fontScale {
      content.dynamicTypeSize(dynamicTypeSize(forFontScale: fontScale))
    } else {
      content
    }
  }
}

/// The system text size whose body text is closest to the default times `scale`.
func dynamicTypeSize(forFontScale scale: Double) -> DynamicTypeSize {
  // Body sizes in points, from the Human Interface Guidelines. 17 is the default.
  let bodySizes: [(DynamicTypeSize, Double)] = [
    (.xSmall, 14), (.small, 15), (.medium, 16), (.large, 17), (.xLarge, 19), (.xxLarge, 21),
    (.xxxLarge, 23), (.accessibility1, 28), (.accessibility2, 33), (.accessibility3, 40),
    (.accessibility4, 47), (.accessibility5, 53),
  ]
  let body = scale * 17
  return bodySizes.min { abs($0.1 - body) < abs($1.1 - body) }?.0 ?? .large
}

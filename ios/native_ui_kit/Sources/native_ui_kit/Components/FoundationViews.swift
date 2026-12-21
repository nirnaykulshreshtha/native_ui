import SwiftUI

struct NativeTextView: View {
  let props: WireTextProps
  let fontScale: Double
  let fillWidth: Bool

  private var font: Font {
    var font: Font =
      if let size = props.fontSize {
        .system(size: CGFloat(size * fontScale))
      } else {
        switch props.role {
        case .display: .largeTitle
        case .headline: .title
        case .title: .headline
        case .body: .body
        case .label: .subheadline
        case .caption: .caption
        }
      }
    if let weight = props.fontWeight {
      font = font.weight(mapFontWeight(weight))
    } else if props.emphasized {
      font = font.bold()
    }
    return font
  }

  var body: some View {
    let (textAlignment, frameAlignment): (TextAlignment, Alignment) =
      switch props.align {
      case .start: (.leading, .leading)
      case .center: (.center, .center)
      case .end: (.trailing, .trailing)
      }
    Text(props.text)
      .font(font)
      .foregroundStyle(props.colorArgb.map(colorFromArgb) ?? Color.primary)
      .multilineTextAlignment(textAlignment)
      .lineLimit(props.maxLines.map { Int($0) })
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: fillWidth ? .infinity : nil, alignment: frameAlignment)
      .accessibilityAddTraits(props.isHeading ? .isHeader : [])
  }
}

struct NativeIconView: View {
  let props: WireIconProps

  var body: some View {
    Image(systemName: sfSymbolName(for: props.icon))
      .resizable()
      .scaledToFit()
      .fontWeight(props.symbolWeight)
      .modifier(NativeSymbolRenderingModeModifier(mode: props.symbolRenderingMode))
      .modifier(SymbolEffectModifier(effect: props.effect))
      .foregroundStyle(props.colorArgb.map(colorFromArgb) ?? Color.primary)
      .frame(width: CGFloat(props.size), height: CGFloat(props.size))
  }
}

/// Repeats an SF Symbol animation unless Reduce Motion is on.
private struct SymbolEffectModifier: ViewModifier {
  let effect: WireSymbolEffect
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    if #available(iOS 17.0, *), effect != .none, !reduceMotion {
      switch effect {
      case .variableColor:
        content.symbolEffect(.variableColor.iterative, options: .repeating)
      case .bounce:
        if #available(iOS 18.0, *) {
          content.symbolEffect(.bounce, options: .repeat(.periodic(delay: 1)))
        } else {
          content.symbolEffect(.pulse, options: .repeating)
        }
      default:
        content.symbolEffect(.pulse, options: .repeating)
      }
    } else {
      content
    }
  }
}

extension View {
  @ViewBuilder
  fileprivate func fontWeight(_ weight: WireFontWeight?) -> some View {
    if #available(iOS 16.0, *), let weight {
      self.fontWeight(mapFontWeight(weight))
    } else {
      self
    }
  }
}

struct NativeDividerView: View {
  let props: WireDividerProps

  var body: some View {
    let color = props.colorArgb.map(colorFromArgb) ?? Color(uiColor: .separator)
    Rectangle()
      .fill(color)
      .frame(
        width: props.vertical ? CGFloat(props.thickness ?? 0.5) : nil,
        height: props.vertical ? nil : CGFloat(props.thickness ?? 0.5)
      )
      .accessibilityHidden(true)
  }
}

struct NativeSurfaceView: View {
  let props: WireSurfaceProps
  let themeGlass: WireLiquidGlassConfig?

  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  var body: some View {
    let radius = CGFloat(props.cornerRadius ?? (props.style == .glass ? 24 : 12))
    let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
    let fill = props.colorArgb.map(colorFromArgb) ?? Color(uiColor: .secondarySystemGroupedBackground)

    switch props.style {
    case .filled:
      shape.fill(fill)
    case .sheet:
      // Only the top corners of a sheet are rounded.
      shape.fill(props.colorArgb.map(colorFromArgb) ?? Color(uiColor: .secondarySystemGroupedBackground))
        .padding(.bottom, -radius)
    case .elevated:
      let elevation = CGFloat(props.elevation ?? 4)
      shape.fill(fill)
        .shadow(color: .black.opacity(0.18), radius: elevation, y: elevation / 2)
    case .outlined:
      shape.fill(fill)
        .overlay(shape.strokeBorder(Color(uiColor: .separator), lineWidth: 1))
    case .glass:
      if reduceTransparency {
        shape.fill(Color(uiColor: .secondarySystemBackground))
      } else if #available(iOS 26.0, *) {
        Color.clear.glassEffect(
          // Flutter content sits on top, so the surface itself takes no touches.
          resolveLiquidGlass(config: props.glass ?? themeGlass, fallbackTintArgb: nil),
          in: shape
        )
      } else {
        shape.fill(.regularMaterial)
      }
    }
  }
}

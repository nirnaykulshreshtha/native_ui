import SwiftUI

struct VariantButtonStyle: ViewModifier {
  let variant: WireButtonVariant

  @ViewBuilder
  func body(content: Content) -> some View {
    switch variant {
    case .automatic: content.buttonStyle(.automatic)
    case .filled: content.buttonStyle(.borderedProminent)
    case .tonal, .elevated, .outlined: content.buttonStyle(.bordered)
    case .text: content.buttonStyle(.borderless)
    case .glass:
      if #available(iOS 26.0, *) {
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
    }
  }
}

struct NativeIconButtonView: View {
  let props: WireIconButtonProps
  let label: String?
  let onPress: @MainActor () -> Void
  let onToggle: @MainActor (Bool) -> Void

  private var side: CGFloat {
    switch props.size {
    case .extraSmall: 28
    case .small: 34
    case .medium: 46
    case .large: 64
    case .extraLarge: 84
    }
  }

  private var variant: WireButtonVariant {
    if let selected = props.selected, props.style != .plain {
      // A selected toggle stands out the way a prominent button does.
      let glass = props.style == .glass || props.style == .glassProminent
      return selected ? (glass ? .glassProminent : .filled) : (glass ? .glass : .tonal)
    }
    return switch props.style {
    case .plain: .text
    case .filled: .filled
    case .tonal: .tonal
    case .outlined: .outlined
    case .glass: .glass
    case .glassProminent: .glassProminent
    }
  }

  var body: some View {
    let selected = props.selected == true
    Button {
      if let value = props.selected { onToggle(!value) } else { onPress() }
    } label: {
      Image(systemName: sfSymbolName(for: selected ? props.selectedIcon ?? props.icon : props.icon))
        .font(.system(size: side * 0.5, weight: .medium))
        .modifier(SymbolReplaceModifier())
        .frame(width: side - 8, height: side - 8)
    }
    .modifier(VariantButtonStyle(variant: variant))
    .modifier(NativeButtonBorderShapeModifier(shape: .circle, cornerRadius: nil))
    .tint(props.tintArgb.map(colorFromArgb))
    .overlay(alignment: .topTrailing) {
      if let badge = props.badge {
        BadgeView(label: badge.isEmpty ? nil : badge, color: .red).accessibilityHidden(true)
      }
    }
    .frame(minWidth: 44, minHeight: 44)
    .accessibilityLabel(label ?? "")
    .accessibilityValue(props.badge ?? "")
    .accessibilityAddTraits(selected ? .isSelected : [])
  }
}

struct NativeButtonGroupView: View {
  let props: WireButtonGroupProps
  let themeGlass: WireLiquidGlassConfig?
  let onPress: @MainActor (Int) -> Void
  let onToggle: @MainActor (Int, Bool) -> Void

  @Namespace private var namespace
  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  private var height: CGFloat {
    switch props.size {
    case .extraSmall: 32
    case .small: 44
    case .medium: 52
    case .large: 64
    case .extraLarge: 80
    }
  }

  var body: some View {
    let gap: CGFloat = props.connected ? 0 : 8
    GlassGroup(spacing: props.connected ? 0 : 16) {
      if #available(iOS 16.0, *) {
        // Long labels or large text stack the buttons instead of cutting them.
        ViewThatFits(in: .horizontal) {
          HStack(spacing: gap) { buttons }
          VStack(spacing: gap) { buttons }
        }
      } else {
        HStack(spacing: gap) { buttons }
      }
    }
    .frame(minHeight: 44)
  }

  private var buttons: some View {
    ForEach(Array(props.items.enumerated()), id: \.offset) { index, item in
      button(index, item)
    }
  }

  private func button(_ index: Int, _ item: WireItem) -> some View {
    let selected = props.selection != .none && props.selected.contains(Int64(index))
    let prominent = selected || item.prominent
    return Button {
      if props.selection == .multiple { onToggle(index, !selected) } else { onPress(index) }
    } label: {
      HStack(spacing: 6) {
        if let icon = item.icon { Image(systemName: sfSymbolName(for: icon)) }
        if let label = item.label { Text(label).lineLimit(1) }
      }
      .font(.body.weight(.medium))
      .foregroundStyle(
        prominent
          ? AnyShapeStyle(.white)
          : item.destructive ? AnyShapeStyle(.red) : AnyShapeStyle(.primary)
      )
      .padding(.horizontal, 14)
      .frame(minWidth: 44, minHeight: height)
      .contentShape(Capsule())
    }
    .buttonStyle(.plain)
    .modifier(
      GlassItemBackground(
        tint: prominent ? (item.destructive ? .red : .accentColor) : nil,
        glass: props.glass ?? themeGlass,
        opaque: reduceTransparency)
    )
    .modifier(GlassUnion(active: props.connected && !prominent, namespace: namespace))
    .disabled(!item.enabled)
    .opacity(item.enabled ? 1 : 0.4)
    .accessibilityLabel(item.semanticLabel ?? item.label ?? "")
    .accessibilityAddTraits(selected ? .isSelected : [])
  }
}

/// Draws connected buttons as one piece of glass.
private struct GlassUnion: ViewModifier {
  let active: Bool
  let namespace: Namespace.ID

  func body(content: Content) -> some View {
    if #available(iOS 26.0, *) {
      content.glassEffectUnion(id: active ? "group" : nil, namespace: namespace)
    } else {
      content
    }
  }
}

/// Entries shared by menus, split buttons, and floating action menus.
struct MenuEntries: View {
  let items: [WireMenuItem]
  let onSelect: @MainActor (Int) -> Void

  var body: some View {
    ForEach(Array(items.enumerated()), id: \.offset) { index, item in
      if item.dividerBefore { Divider() }
      Group {
        if item.checked {
          Toggle(isOn: Binding(get: { true }, set: { _ in onSelect(index) })) { label(item) }
        } else {
          Button(role: item.destructive ? .destructive : nil) {
            onSelect(index)
          } label: {
            label(item)
          }
        }
      }
      .disabled(!item.enabled)
    }
  }

  @ViewBuilder
  private func label(_ item: WireMenuItem) -> some View {
    Text(item.title)
    if let subtitle = item.subtitle { Text(subtitle) }
    if let icon = item.icon { Image(systemName: sfSymbolName(for: icon)) }
  }
}

struct NativeMenuView: View {
  let props: WireMenuProps
  let semanticLabel: String?
  let onSelect: @MainActor (Int) -> Void

  var body: some View {
    Group {
      if props.kind == .split {
        HStack(spacing: 2) {
          Button { onSelect(-1) } label: { title }
          Menu {
            MenuEntries(items: props.items, onSelect: onSelect)
          } label: {
            Image(systemName: "chevron.down").frame(minHeight: 24)
          }
          .accessibilityLabel(props.label ?? "")
          .accessibilityHint(props.items.map(\.title).joined(separator: ", "))
        }
      } else {
        Menu {
          MenuEntries(items: props.items, onSelect: onSelect)
        } label: {
          title
        }
        .accessibilityLabel(semanticLabel ?? props.label ?? "")
      }
    }
    .modifier(VariantButtonStyle(variant: props.variant))
    .buttonBorderShape(.capsule)
    .tint(props.tintArgb.map(colorFromArgb))
    .frame(minHeight: 44)
  }

  private var title: some View {
    HStack(spacing: 6) {
      if let icon = props.icon { Image(systemName: sfSymbolName(for: icon)) }
      if let label = props.label { Text(label).lineLimit(1) }
    }
    .frame(minHeight: 24)
  }
}

struct NativeFabView: View {
  let props: WireFabProps
  let semanticLabel: String?
  let onSelect: @MainActor (Int) -> Void

  private var side: CGFloat {
    switch props.size {
    case .small: 44
    case .regular: 56
    case .medium: 76
    case .large: 92
    }
  }

  var body: some View {
    Group {
      if props.items.isEmpty {
        Button { onSelect(-1) } label: { label }
      } else {
        Menu {
          MenuEntries(items: props.items, onSelect: onSelect)
        } label: {
          label
        }
      }
    }
    .modifier(VariantButtonStyle(variant: .glassProminent))
    .buttonBorderShape(.capsule)
    .tint(props.tintArgb.map(colorFromArgb))
    .accessibilityLabel(semanticLabel ?? props.label ?? "")
  }

  private var label: some View {
    HStack(spacing: 8) {
      Image(systemName: sfSymbolName(for: props.icon))
        .font(.system(size: side * 0.38, weight: .semibold))
      if props.extended, let text = props.label { Text(text).fontWeight(.semibold).lineLimit(1) }
    }
    .frame(minWidth: side - 24, minHeight: side - 14)
  }
}

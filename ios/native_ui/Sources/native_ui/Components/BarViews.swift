import SwiftUI
import UIKit

extension UIView {
  /// Applies what UIKit views do not inherit from the SwiftUI environment.
  func applyNativeTheme(_ theme: WireThemeContext) {
    let attribute: UISemanticContentAttribute =
      theme.textDirection == .rtl ? .forceRightToLeft : .forceLeftToRight
    if semanticContentAttribute != attribute { semanticContentAttribute = attribute }
    tintColor = theme.accentColorArgb.map { UIColor(colorFromArgb($0)) }
  }
}

func symbolImage(_ icon: WireIconToken?) -> UIImage? {
  icon.flatMap { UIImage(systemName: sfSymbolName(for: $0)) }
}

@MainActor
func barButton(_ item: WireItem, action: @escaping @MainActor () -> Void) -> UIBarButtonItem {
  let button = UIBarButtonItem(
    title: item.icon == nil ? item.label : nil,
    image: symbolImage(item.icon),
    primaryAction: nil,
    menu: nil
  )
  button.primaryAction = UIAction(
    title: item.icon == nil ? item.label ?? "" : "",
    image: symbolImage(item.icon)
  ) { _ in action() }
  button.isEnabled = item.enabled
  button.accessibilityLabel = item.semanticLabel ?? item.label
  if item.destructive { button.tintColor = .systemRed }
  if item.prominent {
    if #available(iOS 26.0, *) { button.style = .prominent } else { button.style = .done }
  }
  if #available(iOS 26.0, *), let badge = item.badge { button.badge = .string(badge) }
  return button
}

// MARK: - App bar

struct NativeAppBarView: UIViewRepresentable {
  let props: WireAppBarProps
  let theme: WireThemeContext
  let onPress: @MainActor (Int) -> Void

  @MainActor
  final class Container: UIView, UINavigationBarDelegate {
    let bar = UINavigationBar()
    let item = UINavigationItem()
    var topInset: CGFloat = 0
    var applied: WireAppBarProps?

    override init(frame: CGRect) {
      super.init(frame: frame)
      backgroundColor = .clear
      bar.delegate = self
      bar.directionalLayoutMargins = NSDirectionalEdgeInsets(
        top: 0, leading: 16, bottom: 0, trailing: 16)
      addSubview(bar)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
      super.layoutSubviews()
      bar.frame = CGRect(
        x: 0, y: topInset, width: bounds.width, height: max(0, bounds.height - topInset))
    }

    /// Extends the bar background behind the status bar.
    func position(for bar: UIBarPositioning) -> UIBarPosition { .topAttached }
  }

  func makeUIView(context: Context) -> Container { Container() }

  func updateUIView(_ view: Container, context: Context) {
    view.applyNativeTheme(theme)
    view.bar.applyNativeTheme(theme)
    let previous = view.applied
    guard previous != props else { return }
    view.applied = props
    view.topInset = CGFloat(props.topInset)
    view.setNeedsLayout()

    let animated = previous != nil && !UIAccessibility.isReduceMotionEnabled
    let tall = props.variant == .medium || props.variant == .large
    let large = tall && !props.scrolled
    let item = view.item
    if item.title != props.title {
      if animated {
        let fade = CATransition()
        fade.type = .fade
        fade.duration = 0.2
        view.bar.layer.add(fade, forKey: "title")
      }
      item.title = props.title
    }
    item.largeTitleDisplayMode = large ? .always : .never
    if previous?.leading != props.leading {
      item.setLeftBarButton(
        props.leading.map { leading in barButton(leading) { onPress(-1) } }, animated: animated)
    }
    if previous?.actions != props.actions {
      // UIKit lists trailing items from the edge inwards.
      item.setRightBarButtonItems(
        props.actions.enumerated().reversed().map { index, action in
          barButton(action) { onPress(index) }
        }, animated: animated)
    }
    if #available(iOS 26.0, *) {
      item.subtitle = props.subtitle
    } else {
      item.prompt = tall ? props.subtitle : nil
      item.titleView = tall ? nil : props.subtitle.map { Self.stackedTitle(props.title, $0) }
    }
    view.bar.prefersLargeTitles = large

    let appearance = UINavigationBarAppearance()
    // Like UIKit, show the bar background only once content is under the bar.
    if props.transparent || !props.scrolled {
      appearance.configureWithTransparentBackground()
    } else {
      appearance.configureWithDefaultBackground()
    }
    if let argb = props.backgroundArgb {
      appearance.backgroundColor = UIColor(colorFromArgb(argb))
    }
    view.bar.standardAppearance = appearance
    view.bar.scrollEdgeAppearance = appearance
    if view.bar.items?.isEmpty ?? true { view.bar.setItems([item], animated: false) }
  }

  private static func stackedTitle(_ title: String, _ subtitle: String) -> UIView {
    let titleLabel = UILabel()
    titleLabel.text = title
    titleLabel.font = .preferredFont(forTextStyle: .headline)
    let subtitleLabel = UILabel()
    subtitleLabel.text = subtitle
    subtitleLabel.font = .preferredFont(forTextStyle: .caption1)
    subtitleLabel.textColor = .secondaryLabel
    let stack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
    stack.axis = .vertical
    stack.alignment = .center
    return stack
  }
}

// MARK: - Destinations

struct NativeDestinationsView: View {
  /// The floating bar keeps its full height even without a home indicator.
  private static var minimumTabBarHeight: CGFloat {
    if #available(iOS 26.0, *) { 83 } else { 49 }
  }

  let props: WireDestinationsProps
  let theme: WireThemeContext
  let onSelect: @MainActor (Int) -> Void

  var body: some View {
    switch props.kind {
    case .bottomBar:
      TabBarRepresentable(props: props, theme: theme, onSelect: onSelect)
        .frame(height: max(49 + CGFloat(props.bottomInset), Self.minimumTabBarHeight))
    case .tabs:
      Picker(
        "",
        selection: Binding(get: { Int(props.selectedIndex) }, set: { onSelect($0) })
      ) {
        ForEach(Array(props.items.enumerated()), id: \.offset) { index, item in
          Text(item.label ?? "").tag(index)
        }
      }
      .pickerStyle(.segmented)
      .labelsHidden()
      .frame(minHeight: 44)
    case .rail:
      GlassGroup(spacing: 8) {
        VStack(spacing: 8) {
          ForEach(Array(props.items.enumerated()), id: \.offset) { index, item in
            let selected = index == Int(props.selectedIndex)
            GlassItemButton(
              item: item,
              icon: selected ? item.selectedIcon ?? item.icon : item.icon,
              showLabel: props.showLabels,
              prominent: selected,
              glass: theme.iosGlass
            ) { onSelect(index) }
            .accessibilityAddTraits(selected ? .isSelected : [])
          }
        }
      }
      .frame(maxHeight: .infinity, alignment: .top)
      .padding(.top, 8)
    }
  }
}

private struct TabBarRepresentable: UIViewRepresentable {
  let props: WireDestinationsProps
  let theme: WireThemeContext
  let onSelect: @MainActor (Int) -> Void

  @MainActor
  final class Coordinator: NSObject, UITabBarDelegate {
    var onSelect: @MainActor (Int) -> Void = { _ in }
    var items: [WireItem] = []

    func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) { onSelect(item.tag) }
  }

  func makeCoordinator() -> Coordinator { Coordinator() }

  func makeUIView(context: Context) -> UITabBar {
    let bar = UITabBar()
    bar.delegate = context.coordinator
    return bar
  }

  func updateUIView(_ bar: UITabBar, context: Context) {
    bar.applyNativeTheme(theme)
    context.coordinator.onSelect = onSelect
    if context.coordinator.items != props.items {
      context.coordinator.items = props.items
      bar.items = props.items.enumerated().map { index, item in
        let tab: UITabBarItem
        if item.isSearch && item.icon == nil {
          tab = UITabBarItem(tabBarSystemItem: .search, tag: index)
        } else {
          tab = UITabBarItem(title: item.label, image: symbolImage(item.icon), tag: index)
          tab.selectedImage = symbolImage(item.selectedIcon ?? item.icon)
        }
        tab.badgeValue = item.badge
        tab.isEnabled = item.enabled
        tab.accessibilityLabel = item.semanticLabel
        return tab
      }
    }
    if let argb = props.backgroundArgb {
      let appearance = UITabBarAppearance()
      appearance.configureWithDefaultBackground()
      appearance.backgroundColor = UIColor(colorFromArgb(argb))
      bar.standardAppearance = appearance
      bar.scrollEdgeAppearance = appearance
    }
    let selected = bar.items?[Int(props.selectedIndex)]
    if bar.selectedItem !== selected { bar.selectedItem = selected }
  }
}

// MARK: - Toolbars

struct NativeToolbarView: View {
  let props: WireToolbarProps
  let theme: WireThemeContext
  let onPress: @MainActor (Int) -> Void

  var body: some View {
    if props.kind == .docked {
      ToolbarRepresentable(props: props, theme: theme, onPress: onPress)
        .frame(height: 49)
        .padding(.top, 8)
        .padding(.bottom, max(CGFloat(props.bottomInset), 8))
    } else {
      let layout = ForEach(Array(props.items.enumerated()), id: \.offset) { index, item in
        GlassItemButton(
          item: item,
          icon: item.icon,
          showLabel: item.icon == nil,
          prominent: item.prominent,
          glass: props.glass ?? theme.iosGlass
        ) { onPress(index) }
      }
      GlassGroup(spacing: CGFloat(props.spacing)) {
        if props.vertical {
          VStack(spacing: CGFloat(props.spacing)) { layout }
        } else {
          HStack(spacing: CGFloat(props.spacing)) { layout }
        }
      }
    }
  }
}

private struct ToolbarRepresentable: UIViewRepresentable {
  let props: WireToolbarProps
  let theme: WireThemeContext
  let onPress: @MainActor (Int) -> Void

  @MainActor
  final class Coordinator { var items: [WireItem] = [] }

  func makeCoordinator() -> Coordinator { Coordinator() }

  func makeUIView(context: Context) -> UIToolbar {
    // A non-zero frame avoids UIKit's constraint warnings for an empty toolbar.
    UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 49))
  }

  func updateUIView(_ bar: UIToolbar, context: Context) {
    bar.applyNativeTheme(theme)
    guard context.coordinator.items != props.items else { return }
    context.coordinator.items = props.items
    var items: [UIBarButtonItem] = []
    for (index, item) in props.items.enumerated() {
      if index > 0 { items.append(.flexibleSpace()) }
      items.append(barButton(item) { onPress(index) })
    }
    let animated = !(bar.items?.isEmpty ?? true) && !UIAccessibility.isReduceMotionEnabled
    bar.setItems(items, animated: animated)
  }
}

/// Lets nearby glass shapes blend on iOS 26+, and shares one material before.
struct GlassGroup<Content: View>: View {
  let spacing: CGFloat
  @ViewBuilder let content: () -> Content

  var body: some View {
    if #available(iOS 26.0, *) {
      GlassEffectContainer(spacing: spacing, content: content)
    } else {
      content()
        .padding(4)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
  }
}

/// One glass button of a toolbar or rail.
struct GlassItemButton: View {
  let item: WireItem
  let icon: WireIconToken?
  let showLabel: Bool
  let prominent: Bool
  let glass: WireLiquidGlassConfig?
  let action: @MainActor () -> Void

  @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

  var body: some View {
    let tint: Color = item.destructive ? .red : .accentColor
    Button(role: item.destructive ? .destructive : nil, action: action) {
      VStack(spacing: 2) {
        if let icon { Image(systemName: sfSymbolName(for: icon)).font(.body.weight(.medium)) }
        if showLabel, let label = item.label {
          Text(label).font(icon == nil ? .body : .caption2).lineLimit(1)
        }
      }
      .foregroundStyle(
        prominent
          ? AnyShapeStyle(.white)
          : item.destructive ? AnyShapeStyle(.red) : AnyShapeStyle(.primary)
      )
      .padding(.horizontal, showLabel ? 12 : 0)
      .frame(minWidth: 48, minHeight: 48)
      .contentShape(Capsule())
    }
    .buttonStyle(.plain)
    // Inside the glass effect: a glass container draws anything outside it below.
    .overlay(alignment: .topTrailing) {
      if let badge = item.badge {
        Text(badge)
          .font(.caption2.bold())
          .foregroundStyle(.white)
          .padding(.horizontal, 5)
          .frame(minWidth: 18, minHeight: 18)
          .background(Color.red, in: Capsule())
          .accessibilityHidden(true)
      }
    }
    .modifier(
      GlassItemBackground(
        tint: prominent ? tint : nil, glass: glass, opaque: reduceTransparency)
    )
    .disabled(!item.enabled)
    .opacity(item.enabled ? 1 : 0.4)
    .accessibilityLabel(item.semanticLabel ?? item.label ?? "")
    .accessibilityValue(item.badge ?? "")
  }
}

struct GlassItemBackground: ViewModifier {
  let tint: Color?
  let glass: WireLiquidGlassConfig?
  let opaque: Bool

  @ViewBuilder
  func body(content: Content) -> some View {
    if opaque {
      content.background(tint ?? Color(uiColor: .secondarySystemBackground), in: Capsule())
    } else if #available(iOS 26.0, *) {
      let base = resolveLiquidGlass(config: glass, fallbackTintArgb: nil)
      content.glassEffect(tint.map { base.tint($0) } ?? base, in: .capsule)
    } else {
      content.background(tint ?? .clear, in: Capsule())
    }
  }
}

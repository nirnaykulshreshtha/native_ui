import SwiftUI

/// Root of every hosted component: applies the shared theme environment, then
/// renders the component described by the current config.
struct NativeRootView: View {
  @ObservedObject var viewState: NativeViewState
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    if let config = viewState.config {
      let theme = config.theme
      let colorScheme: ColorScheme? = switch theme.brightnessOverride {
      case .light: .light
      case .dark: .dark
      case .system: nil
      }
      let layoutDirection: LayoutDirection =
        theme.textDirection == .rtl ? .rightToLeft : .leftToRight
      let themeTint = theme.accentColorArgb.map(colorFromArgb)

      componentView(config: config)
        .modifier(OptionalTintModifier(color: themeTint))
        .modifier(OptionalColorSchemeModifier(colorScheme: colorScheme))
        .modifier(OptionalDynamicTypeModifier(fontScale: theme.fontScale))
        .environment(\.layoutDirection, layoutDirection)
        .environment(\.nativeImages, viewState.images)
        .modifier(OptionalLocaleModifier(localeTag: theme.localeTag))
    } else {
      Color.clear
    }
  }

  /// Maps each component's props to its SwiftUI view.
  @ViewBuilder
  private func componentView(config: WireViewConfig) -> some View {
    if let props = config.props as? WireButtonProps {
      NativeButtonView(
        config: config,
        props: props,
        reduceMotion: reduceMotion,
        onPressed: { viewState.emitPressed() }
      )
    } else {
      otherComponent(config: config)
        .frame(
          maxWidth: config.fillWidth ? .infinity : nil,
          maxHeight: config.fillHeight ? .infinity : nil
        )
        .modifier(SharedAccessibilityModifier(config: config))
        .disabled(config.props.isControl && !config.enabled)
        .animation(
          reduceMotion || !config.props.animatesChanges ? nil : .easeInOut(duration: 0.25),
          value: config.revision)
    }
  }

  @ViewBuilder
  private func otherComponent(config: WireViewConfig) -> some View {
    switch config.props {
    case let props as WireTextProps:
      NativeTextView(props: props, fontScale: config.theme.fontScale, fillWidth: config.fillWidth)
    case let props as WireIconProps:
      NativeIconView(props: props)
    case let props as WireDividerProps:
      NativeDividerView(props: props)
    case let props as WireSurfaceProps:
      NativeSurfaceView(props: props, themeGlass: config.theme.iosGlass)
    case let props as WireAppBarProps:
      NativeAppBarView(props: props, theme: config.theme, onPress: viewState.pressItem)
    case let props as WireDestinationsProps:
      NativeDestinationsView(
        props: props, theme: config.theme, onSelect: viewState.selectDestination)
    case let props as WireToolbarProps:
      NativeToolbarView(props: props, theme: config.theme, onPress: viewState.pressItem)
    case let props as WireListSectionProps:
      NativeListSectionView(
        props: props,
        theme: config.theme,
        onPress: viewState.pressItem,
        onToggle: viewState.toggleRow,
        onHeightChanged: { viewState.onMeasureRequested?() }
      )
      .id(props.inset)
    default:
      controlComponent(config: config)
    }
  }

  @ViewBuilder
  private func controlComponent(config: WireViewConfig) -> some View {
    switch config.props {
    case let props as WireToggleProps:
      NativeToggleView(props: props, onChange: viewState.setToggle)
    case let props as WireChipProps:
      NativeChipView(props: props, onPress: viewState.pressItem)
    case let props as WireIconButtonProps:
      NativeIconButtonView(
        props: props, label: config.semanticLabel,
        onPress: { viewState.emit(WirePressedEvent()) }, onToggle: viewState.setIconToggle)
    case let props as WireSliderProps:
      NativeSliderView(props: props, onChange: viewState.setRange)
    case let props as WireStepperProps:
      NativeStepperView(props: props, onChange: viewState.setStepper)
    case let props as WirePickerProps:
      NativePickerView(props: props, onSelect: viewState.selectOption)
    case let props as WireDateProps:
      NativeDateView(props: props, onChange: viewState.setDates)
    case let props as WireTextFieldProps:
      NativeTextFieldView(
        props: props, onText: viewState.setText,
        onSubmit: { viewState.emit(WireTextSubmittedEvent(text: $0)) },
        onFocus: viewState.setFocused)
    default:
      contentComponent(config: config)
    }
  }

  @ViewBuilder
  private func contentComponent(config: WireViewConfig) -> some View {
    switch config.props {
    case let props as WireButtonGroupProps:
      NativeButtonGroupView(
        props: props, themeGlass: config.theme.iosGlass,
        onPress: viewState.pressGroupItem, onToggle: viewState.toggleGroupItem)
    case let props as WireMenuProps:
      NativeMenuView(
        props: props, semanticLabel: config.semanticLabel, onSelect: viewState.pressItem)
    case let props as WireFabProps:
      NativeFabView(
        props: props, semanticLabel: config.semanticLabel, onSelect: viewState.pressItem)
    case let props as WireProgressProps:
      NativeProgressView(props: props)
    case let props as WireBadgeProps:
      BadgeView(label: props.label, color: props.colorArgb.map(colorFromArgb) ?? .red)
    case let props as WireBannerProps:
      NativeBannerView(props: props, onPress: viewState.pressItem)
    case let props as WireRichTextProps:
      NativeRichTextView(
        props: props, fontScale: config.theme.fontScale, fillWidth: config.fillWidth,
        onPress: viewState.pressItem)
    case let props as WireImageProps:
      NativeImageView(props: props) { viewState.emit(WireImageEvent(loaded: $0)) }
    case let props as WireCarouselProps:
      NativeCarouselView(props: props, onPress: viewState.pressItem)
    case let props as WireDialogProps:
      NativeDialogView(props: props, theme: config.theme, onSelect: viewState.pressItem)
    default:
      EmptyView()
    }
  }
}

extension WireComponentProps {
  /// Whether a missing callback means the control is disabled.
  fileprivate var isControl: Bool {
    self is WireToggleProps || self is WireChipProps || self is WireIconButtonProps
      || self is WireSliderProps || self is WireStepperProps || self is WirePickerProps
      || self is WireDateProps || self is WireTextFieldProps || self is WireMenuProps
      || self is WireFabProps
  }

  /// Components whose value changes should glide. Text input and system controls
  /// animate by themselves.
  fileprivate var animatesChanges: Bool {
    self is WireSurfaceProps || self is WireIconProps || self is WireDestinationsProps
      || self is WireToolbarProps || self is WireButtonGroupProps || self is WireChipProps
      || self is WireToggleProps || self is WireIconButtonProps || self is WireProgressProps
      || self is WireBadgeProps || self is WireFabProps
      || (self as? WirePickerProps)?.kind == .radio
  }
}

private struct SharedAccessibilityModifier: ViewModifier {
  let config: WireViewConfig

  @ViewBuilder
  func body(content: Content) -> some View {
    let labelled = content.accessibilityIdentifier(config.testId ?? "")
    if let label = config.semanticLabel {
      labelled.accessibilityLabel(label)
    } else if config.props is WireIconProps || config.props is WireSurfaceProps
      || config.props is WireImageProps
    {
      labelled.accessibilityHidden(true)
    } else {
      labelled
    }
  }
}

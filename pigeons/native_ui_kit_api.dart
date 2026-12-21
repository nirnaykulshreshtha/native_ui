import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'native_ui_kit',
    dartOut: 'lib/src/bridge/messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/dev/nativeui/native_ui_kit/bridge/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.nativeui.native_ui_kit.bridge'),
    swiftOut: ['ios/native_ui_kit/Sources/native_ui_kit/Bridge/Messages.g.swift'],
    swiftOptions: SwiftOptions(),
  ),
)
enum WireBackendKind { compose, swiftui, fake, unsupported }

enum WireTextDirection { ltr, rtl }

enum WireBrightnessOverride { system, light, dark }

enum WireFontWeight {
  ultraLight,
  thin,
  light,
  regular,
  medium,
  semibold,
  bold,
  heavy,
  black,
}

enum WireIconToken {
  add,
  arrowForward,
  arrowBack,
  check,
  close,
  delete,
  edit,
  favorite,
  home,
  info,
  mail,
  menu,
  moreVert,
  notifications,
  person,
  play,
  refresh,
  search,
  settings,
  share,
  star,
  warning,
  chevronBack,
  chevronForward,
  chevronUp,
  chevronDown,
  addCircle,
  checkCircle,
  account,
  calendar,
  phone,
  lock,
  location,
  send,
  cart,
  like,
  list,
  logout,
  tools,
  face,
  favoriteOutline,
}

enum WireButtonIconPosition { leading, trailing }

enum WireButtonVariant {
  automatic,
  filled,
  tonal,
  elevated,
  outlined,
  text,
  glass,
  glassProminent,
}

enum WireIosButtonStyle {
  automatic,
  plain,
  borderless,
  bordered,
  borderedProminent,
  glass,
  glassProminent,
  customGlass,
}

enum WireLiquidGlassVariant { regular, clear, identity }

enum WireIosButtonRole { standard, destructive, cancel, confirm, close }

enum WireIosButtonBorderShape { automatic, capsule, circle, roundedRectangle }

enum WireIosControlSize { mini, small, regular, large, extraLarge }

enum WireIosButtonSizing { automatic, fitted, flexible }

enum WireIosButtonRepeatBehavior { automatic, enabled, disabled }

enum WireSfSymbolRenderingMode { monochrome, hierarchical, palette, multicolor }

enum WireAndroidButtonStyle { filled, tonal, elevated, outlined, text }

enum WireAndroidButtonSize { extraSmall, small, medium, large, extraLarge }

enum WireAndroidButtonShape { automatic, none, pill, square, rounded, cut }

enum WireAndroidMotionScheme { expressive, standard }

enum WireAndroidButtonWidth { wrapContent, fillMaxWidth }

enum WireDiagnosticCode {
  unsupportedPlatform,
  unsupportedCapability,
  unsupportedProtocol,
  invalidPayload,
  staleViewOrEvent,
  bridgeFailure,
  rendererFailure,
  lifecycleMisuse,
  measurementFailure,
}

class WireCapabilities {
  WireCapabilities({
    required this.backend,
    required this.backendVersion,
    required this.osVersion,
    required this.engineId,
    required this.protocolMajor,
    required this.protocolMinor,
    required this.supportedComponents,
    required this.supportedFeatures,
  });

  WireBackendKind backend;
  String backendVersion;
  String osVersion;
  int engineId;
  int protocolMajor;
  int protocolMinor;
  List<String> supportedComponents;
  List<String> supportedFeatures;
}

class WireEdgeInsets {
  WireEdgeInsets({
    required this.start,
    required this.top,
    required this.end,
    required this.bottom,
  });

  double start;
  double top;
  double end;
  double bottom;
}

class WireLiquidGlassConfig {
  WireLiquidGlassConfig({
    required this.variant,
    this.tintArgb,
    required this.interactive,
  });

  WireLiquidGlassVariant variant;
  int? tintArgb;
  bool interactive;
}

class WireIosButtonOptions {
  WireIosButtonOptions({
    this.style,
    this.glass,
    this.role,
    this.borderShape,
    this.cornerRadius,
    this.controlSize,
    this.sizing,
    this.repeatBehavior,
    this.tintArgb,
    this.foregroundColorArgb,
    this.fontSize,
    this.fontWeight,
    this.maxLines,
    this.symbolRenderingMode,
    this.iconSize,
    this.contentPadding,
    this.disableAnimations,
  });

  WireIosButtonStyle? style;
  WireLiquidGlassConfig? glass;
  WireIosButtonRole? role;
  WireIosButtonBorderShape? borderShape;
  double? cornerRadius;
  WireIosControlSize? controlSize;
  WireIosButtonSizing? sizing;
  WireIosButtonRepeatBehavior? repeatBehavior;
  int? tintArgb;
  int? foregroundColorArgb;
  double? fontSize;
  WireFontWeight? fontWeight;
  int? maxLines;
  WireSfSymbolRenderingMode? symbolRenderingMode;
  double? iconSize;
  WireEdgeInsets? contentPadding;
  bool? disableAnimations;
}

class WireAndroidButtonColors {
  WireAndroidButtonColors({
    this.containerColorArgb,
    this.contentColorArgb,
    this.disabledContainerColorArgb,
    this.disabledContentColorArgb,
  });

  int? containerColorArgb;
  int? contentColorArgb;
  int? disabledContainerColorArgb;
  int? disabledContentColorArgb;
}

class WireAndroidButtonElevation {
  WireAndroidButtonElevation({
    this.defaultElevation,
    this.pressedElevation,
    this.focusedElevation,
    this.hoveredElevation,
    this.disabledElevation,
  });

  double? defaultElevation;
  double? pressedElevation;
  double? focusedElevation;
  double? hoveredElevation;
  double? disabledElevation;
}

class WireAndroidBorderStroke {
  WireAndroidBorderStroke({required this.width, required this.colorArgb});

  double width;
  int colorArgb;
}

class WireAndroidButtonOptions {
  WireAndroidButtonOptions({
    this.style,
    this.size,
    this.shape,
    this.cornerRadius,
    this.pressedShape,
    this.pressedCornerRadius,
    this.motionScheme,
    this.colors,
    this.elevation,
    this.border,
    this.contentPadding,
    this.widthSizing,
    this.iconSize,
    this.iconSpacing,
    this.fontSize,
    this.fontWeight,
    this.maxLines,
    this.softWrap,
    this.useDynamicColor,
  });

  WireAndroidButtonStyle? style;
  WireAndroidButtonSize? size;
  WireAndroidButtonShape? shape;
  double? cornerRadius;
  WireAndroidButtonShape? pressedShape;
  double? pressedCornerRadius;
  WireAndroidMotionScheme? motionScheme;
  WireAndroidButtonColors? colors;
  WireAndroidButtonElevation? elevation;
  WireAndroidBorderStroke? border;
  WireEdgeInsets? contentPadding;
  WireAndroidButtonWidth? widthSizing;
  double? iconSize;
  double? iconSpacing;
  double? fontSize;
  WireFontWeight? fontWeight;
  int? maxLines;
  bool? softWrap;
  bool? useDynamicColor;
}

class WireThemeContext {
  WireThemeContext({
    required this.brightnessOverride,
    this.accentColorArgb,
    required this.fontScale,
    required this.textDirection,
    this.localeTag,
    this.iosGlass,
    this.androidMotionScheme,
    this.androidUseDynamicColor,
    this.androidUseExpressiveTheme,
    this.androidSeedColorArgb,
  });

  WireBrightnessOverride brightnessOverride;
  int? accentColorArgb;
  double fontScale;
  WireTextDirection textDirection;
  String? localeTag;
  WireLiquidGlassConfig? iosGlass;
  WireAndroidMotionScheme? androidMotionScheme;
  bool? androidUseDynamicColor;
  bool? androidUseExpressiveTheme;
  int? androidSeedColorArgb;
}

/// Component-specific properties carried by [WireViewConfig]. Each component
/// adds exactly one subclass.
sealed class WireComponentProps {}

class WireButtonProps extends WireComponentProps {
  WireButtonProps({
    this.label,
    this.icon,
    required this.iconPosition,
    required this.variant,
    required this.loading,
    this.tintColorArgb,
    this.iosOptions,
    this.androidOptions,
  });

  String? label;
  WireIconToken? icon;
  WireButtonIconPosition iconPosition;
  WireButtonVariant variant;
  bool loading;
  int? tintColorArgb;
  WireIosButtonOptions? iosOptions;
  WireAndroidButtonOptions? androidOptions;
}

enum WireTextRole { display, headline, title, body, label, caption }

enum WireTextAlign { start, center, end }

class WireTextProps extends WireComponentProps {
  WireTextProps({
    required this.text,
    required this.role,
    required this.align,
    required this.emphasized,
    required this.isHeading,
    this.colorArgb,
    this.fontSize,
    this.fontWeight,
    this.maxLines,
  });

  String text;
  WireTextRole role;
  WireTextAlign align;
  bool emphasized;
  bool isHeading;
  int? colorArgb;
  double? fontSize;
  WireFontWeight? fontWeight;
  int? maxLines;
}

enum WireSymbolEffect { none, pulse, variableColor, bounce }

class WireIconProps extends WireComponentProps {
  WireIconProps({
    required this.icon,
    required this.size,
    this.colorArgb,
    this.symbolRenderingMode,
    this.symbolWeight,
    this.effect = WireSymbolEffect.none,
  });

  WireIconToken icon;
  double size;
  int? colorArgb;
  WireSfSymbolRenderingMode? symbolRenderingMode;
  WireFontWeight? symbolWeight;

  /// Looping SF Symbol animation, iOS 17+.
  WireSymbolEffect effect;
}

class WireDividerProps extends WireComponentProps {
  WireDividerProps({required this.vertical, this.thickness, this.colorArgb});

  bool vertical;
  double? thickness;
  int? colorArgb;
}

enum WireSurfaceStyle { filled, elevated, outlined, glass, sheet }

/// Native surface drawn behind Flutter content (cards, glass containers).
class WireSurfaceProps extends WireComponentProps {
  WireSurfaceProps({
    required this.style,
    this.cornerRadius,
    this.colorArgb,
    this.elevation,
    this.glass,
  });

  WireSurfaceStyle style;
  double? cornerRadius;
  int? colorArgb;
  double? elevation;
  WireLiquidGlassConfig? glass;
}

/// One tappable entry in a bar, toolbar, or navigation control.
class WireItem {
  WireItem({
    this.icon,
    this.selectedIcon,
    this.label,
    this.semanticLabel,
    this.badge,
    required this.enabled,
    required this.prominent,
    required this.destructive,
    required this.isSearch,
  });

  WireIconToken? icon;
  WireIconToken? selectedIcon;
  String? label;
  String? semanticLabel;
  String? badge;
  bool enabled;
  bool prominent;
  bool destructive;
  bool isSearch;
}

enum WireAppBarVariant { standard, centered, medium, large }

class WireAppBarProps extends WireComponentProps {
  WireAppBarProps({
    required this.title,
    this.subtitle,
    this.leading,
    required this.actions,
    required this.variant,
    required this.topInset,
    required this.transparent,
    required this.scrolled,
    this.backgroundArgb,
  });

  String title;
  String? subtitle;
  WireItem? leading;
  List<WireItem> actions;
  WireAppBarVariant variant;
  double topInset;
  bool transparent;

  /// Whether content has scrolled under the bar; tall bars then collapse.
  bool scrolled;
  int? backgroundArgb;
}

enum WireDestinationsKind { bottomBar, rail, tabs }

/// Single-selection navigation: bottom bar, rail, or tabs.
class WireDestinationsProps extends WireComponentProps {
  WireDestinationsProps({
    required this.kind,
    required this.items,
    required this.selectedIndex,
    required this.bottomInset,
    required this.scrollable,
    required this.showLabels,
    this.backgroundArgb,
  });

  WireDestinationsKind kind;
  List<WireItem> items;
  int selectedIndex;
  double bottomInset;
  bool scrollable;
  bool showLabels;
  int? backgroundArgb;
}

enum WireToolbarKind { floating, docked }

class WireToolbarProps extends WireComponentProps {
  WireToolbarProps({
    required this.kind,
    required this.items,
    required this.vertical,
    required this.vibrant,
    required this.spacing,
    required this.bottomInset,
    this.glass,
  });

  WireToolbarKind kind;
  List<WireItem> items;
  bool vertical;
  bool vibrant;
  double spacing;
  double bottomInset;
  WireLiquidGlassConfig? glass;
}

enum WireListAccessory { none, disclosure, checkmark, toggle }

class WireListRow {
  WireListRow({
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColorArgb,
    this.trailingText,
    required this.accessory,
    required this.value,
    required this.enabled,
    required this.tappable,
    required this.destructive,
  });

  String title;
  String? subtitle;
  WireIconToken? icon;
  int? iconColorArgb;
  String? trailingText;
  WireListAccessory accessory;
  bool value;
  bool enabled;
  bool tappable;
  bool destructive;
}

class WireListSectionProps extends WireComponentProps {
  WireListSectionProps({
    this.header,
    this.footer,
    required this.rows,
    required this.inset,
  });

  String? header;
  String? footer;
  List<WireListRow> rows;
  bool inset;
}

enum WireToggleKind { toggle, checkbox, button }

/// Switch, checkbox, or toggle button. A null value is indeterminate.
class WireToggleProps extends WireComponentProps {
  WireToggleProps({
    required this.kind,
    this.value,
    required this.tristate,
    this.label,
    this.icon,
    this.tintArgb,
  });
  WireToggleKind kind;
  bool? value;
  bool tristate;
  String? label;
  WireIconToken? icon;
  int? tintArgb;
}

enum WireChipKind { assist, filter, input, suggestion }

class WireChipProps extends WireComponentProps {
  WireChipProps({
    required this.kind,
    required this.label,
    this.icon,
    required this.selected,
    required this.removable,
    required this.elevated,
    this.tintArgb,
  });
  WireChipKind kind;
  String label;
  WireIconToken? icon;
  bool selected;
  bool removable;
  bool elevated;
  int? tintArgb;
}

enum WireIconButtonStyle {
  plain,
  filled,
  tonal,
  outlined,
  glass,
  glassProminent,
}

/// A non-null [selected] makes it a toggle.
class WireIconButtonProps extends WireComponentProps {
  WireIconButtonProps({
    required this.icon,
    this.selectedIcon,
    required this.style,
    required this.size,
    this.selected,
    this.badge,
    this.tintArgb,
  });
  WireIconToken icon;
  WireIconToken? selectedIcon;
  WireIconButtonStyle style;
  WireAndroidButtonSize size;
  bool? selected;
  String? badge;
  int? tintArgb;
}

/// Slider, or range slider when [end] is set. [steps] counts intervals; 0 is continuous.
class WireSliderProps extends WireComponentProps {
  WireSliderProps({
    required this.start,
    this.end,
    required this.min,
    required this.max,
    required this.steps,
    this.tintArgb,
    this.minIcon,
    this.maxIcon,
  });
  double start;
  double? end;
  double min;
  double max;
  int steps;
  int? tintArgb;
  WireIconToken? minIcon;
  WireIconToken? maxIcon;
}

class WireStepperProps extends WireComponentProps {
  WireStepperProps({
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    this.label,
    required this.valueText,
  });
  double value;
  double min;
  double max;
  double step;
  String? label;
  String valueText;
}

enum WirePickerKind { menu, wheel, segmented, radio }

/// Single choice. A [selectedIndex] of -1 means nothing is chosen yet.
class WirePickerProps extends WireComponentProps {
  WirePickerProps({
    required this.kind,
    this.label,
    required this.options,
    required this.selectedIndex,
  });
  WirePickerKind kind;
  String? label;
  List<WireItem> options;
  int selectedIndex;
}

enum WireGroupSelection { none, single, multiple }

class WireButtonGroupProps extends WireComponentProps {
  WireButtonGroupProps({
    required this.items,
    required this.selected,
    required this.selection,
    required this.connected,
    required this.size,
    this.glass,
  });
  List<WireItem> items;
  List<int> selected;
  WireGroupSelection selection;
  bool connected;
  WireAndroidButtonSize size;
  WireLiquidGlassConfig? glass;
}

class WireMenuItem {
  WireMenuItem({
    required this.title,
    this.subtitle,
    this.icon,
    required this.enabled,
    required this.destructive,
    required this.checked,
    required this.isCancel,
    required this.dividerBefore,
  });
  String title;
  String? subtitle;
  WireIconToken? icon;
  bool enabled;
  bool destructive;
  bool checked;
  bool isCancel;
  bool dividerBefore;
}

enum WireMenuKind { menu, split }

/// Button that opens a menu. Pressing the split primary button reports index -1.
class WireMenuProps extends WireComponentProps {
  WireMenuProps({
    required this.kind,
    this.label,
    this.icon,
    required this.items,
    required this.variant,
    this.tintArgb,
  });
  WireMenuKind kind;
  String? label;
  WireIconToken? icon;
  List<WireMenuItem> items;
  WireButtonVariant variant;
  int? tintArgb;
}

enum WireFabSize { small, regular, medium, large }

/// Floating action button. With [items] it opens an action menu.
class WireFabProps extends WireComponentProps {
  WireFabProps({
    required this.icon,
    this.label,
    required this.size,
    required this.extended,
    required this.items,
    this.tintArgb,
  });
  WireIconToken icon;
  String? label;
  WireFabSize size;
  bool extended;
  List<WireMenuItem> items;
  int? tintArgb;
}

enum WireTextFieldKind { field, search, editor }

enum WireTextFieldStyle { automatic, outlined, filled, plain }

enum WireKeyboardType { text, email, number, decimal, phone, url }

enum WireInputAction { done, next, search, send, go, newline }

enum WireCapitalization { none, words, sentences, characters }

class WireTextFieldProps extends WireComponentProps {
  WireTextFieldProps({
    required this.kind,
    required this.style,
    required this.text,
    this.label,
    this.placeholder,
    this.helperText,
    this.errorText,
    this.prefix,
    this.suffix,
    this.leadingIcon,
    this.trailingIcon,
    required this.secure,
    required this.readOnly,
    required this.autocorrect,
    required this.keyboardType,
    required this.inputAction,
    required this.capitalization,
    this.maxLength,
    required this.minLines,
    required this.maxLines,
    required this.focused,
    this.tintArgb,
  });
  WireTextFieldKind kind;
  WireTextFieldStyle style;
  String text;
  String? label;
  String? placeholder;
  String? helperText;
  String? errorText;
  String? prefix;
  String? suffix;
  WireIconToken? leadingIcon;
  WireIconToken? trailingIcon;
  bool secure;
  bool readOnly;
  bool autocorrect;
  WireKeyboardType keyboardType;
  WireInputAction inputAction;
  WireCapitalization capitalization;
  int? maxLength;
  int minLines;
  int maxLines;
  bool focused;
  int? tintArgb;
}

enum WireDateKind { date, time, dateTime, range }

enum WireDateDisplay { compact, inline, wheel }

/// Times are wall-clock values encoded as UTC milliseconds, so no time zone applies.
class WireDateProps extends WireComponentProps {
  WireDateProps({
    required this.kind,
    required this.display,
    this.startMs,
    this.endMs,
    required this.minMs,
    required this.maxMs,
    this.label,
    required this.use24Hour,
  });
  WireDateKind kind;
  WireDateDisplay display;
  int? startMs;
  int? endMs;
  int minMs;
  int maxMs;
  String? label;
  bool use24Hour;
}

enum WireProgressKind { loading, containedLoading, linear, circular }

class WireProgressProps extends WireComponentProps {
  WireProgressProps({
    required this.kind,
    this.value,
    required this.wavy,
    this.colorArgb,
    this.trackArgb,
    this.size,
  });
  WireProgressKind kind;
  double? value;
  bool wavy;
  int? colorArgb;
  int? trackArgb;
  double? size;
}

class WireBadgeProps extends WireComponentProps {
  WireBadgeProps({this.label, this.colorArgb});
  String? label;
  int? colorArgb;
}

enum WireBannerKind { banner, snackbar, tooltip }

/// Message surface. Index 0 is the action and -1 is close.
class WireBannerProps extends WireComponentProps {
  WireBannerProps({
    required this.kind,
    this.title,
    required this.message,
    this.icon,
    this.tintArgb,
    this.actionLabel,
    required this.closable,
  });
  WireBannerKind kind;
  String? title;
  String message;
  WireIconToken? icon;
  int? tintArgb;
  String? actionLabel;
  bool closable;
}

class WireTextSpan {
  WireTextSpan({
    required this.text,
    this.colorArgb,
    this.fontSize,
    this.fontWeight,
    required this.italic,
    required this.underline,
    required this.strikethrough,
    required this.tappable,
  });
  String text;
  int? colorArgb;
  double? fontSize;
  WireFontWeight? fontWeight;
  bool italic;
  bool underline;
  bool strikethrough;
  bool tappable;
}

class WireRichTextProps extends WireComponentProps {
  WireRichTextProps({
    required this.spans,
    required this.role,
    required this.align,
    this.maxLines,
  });
  List<WireTextSpan> spans;
  WireTextRole role;
  WireTextAlign align;
  int? maxLines;
}

enum WireImageKind { asset, network, file, memory }

enum WireImageFit { contain, cover, fill }

class WireImageSource {
  WireImageSource({required this.kind, this.path, this.bytes});
  WireImageKind kind;
  String? path;
  Uint8List? bytes;
}

class WireImageProps extends WireComponentProps {
  WireImageProps({
    required this.source,
    required this.fit,
    required this.cornerRadius,
    this.tintArgb,
  });
  WireImageSource source;
  WireImageFit fit;
  double cornerRadius;
  int? tintArgb;
}

class WireCarouselItem {
  WireCarouselItem({
    this.image,
    this.title,
    this.subtitle,
    this.semanticLabel,
    this.colorArgb,
  });
  WireImageSource? image;
  String? title;
  String? subtitle;
  String? semanticLabel;
  int? colorArgb;
}

enum WireCarouselKind { hero, multiBrowse, uncontained }

class WireCarouselProps extends WireComponentProps {
  WireCarouselProps({
    required this.kind,
    required this.items,
    required this.height,
    required this.itemWidth,
    required this.spacing,
    required this.cornerRadius,
    required this.contentInset,
  });
  WireCarouselKind kind;
  List<WireCarouselItem> items;
  double height;
  double itemWidth;
  double spacing;
  double cornerRadius;
  double contentInset;
}

enum WireDialogKind { alert, actionSheet, menu }

/// Presented while its view exists. Index -1 reports a dismissal.
class WireDialogProps extends WireComponentProps {
  WireDialogProps({
    required this.kind,
    this.title,
    this.message,
    this.icon,
    required this.actions,
    required this.dismissible,
    this.anchorX,
    this.anchorY,
  });
  WireDialogKind kind;
  String? title;
  String? message;
  WireIconToken? icon;
  List<WireMenuItem> actions;
  bool dismissible;
  double? anchorX;
  double? anchorY;
}

/// Full state of one native view instance: identity, revision, and everything
/// components share, plus the component's own [props].
class WireViewConfig {
  WireViewConfig({
    required this.protocolMajor,
    required this.protocolMinor,
    required this.viewId,
    required this.generation,
    required this.revision,
    required this.actionId,
    required this.enabled,
    required this.ackedEventSequence,
    required this.fillWidth,
    required this.fillHeight,
    this.semanticLabel,
    this.semanticHint,
    this.testId,
    this.maxConstraintWidth,
    this.maxConstraintHeight,
    required this.theme,
    required this.props,
  });

  int protocolMajor;
  int protocolMinor;
  String viewId;
  int generation;
  int revision;
  String actionId;
  bool enabled;

  /// Last native event Dart had handled when it built this config. While native
  /// is ahead, it keeps its own controlled values.
  int ackedEventSequence;
  bool fillWidth;
  bool fillHeight;
  String? semanticLabel;
  String? semanticHint;
  String? testId;
  double? maxConstraintWidth;
  double? maxConstraintHeight;
  WireThemeContext theme;
  WireComponentProps props;
}

/// Component-specific payload carried by [WireViewEvent].
sealed class WireEventPayload {}

class WirePressedEvent extends WireEventPayload {}

/// Index -1 is an app bar's leading item.
class WireItemPressedEvent extends WireEventPayload {
  WireItemPressedEvent({required this.index});

  int index;
}

class WireItemToggledEvent extends WireEventPayload {
  WireItemToggledEvent({required this.index, required this.value});

  int index;
  bool value;
}

enum WireChangePhase { start, change, end }

class WireToggledEvent extends WireEventPayload {
  WireToggledEvent({this.value});
  bool? value;
}

class WireRangeEvent extends WireEventPayload {
  WireRangeEvent({required this.phase, required this.start, this.end});
  WireChangePhase phase;
  double start;
  double? end;
}

class WireTextChangedEvent extends WireEventPayload {
  WireTextChangedEvent({required this.text});
  String text;
}

class WireTextSubmittedEvent extends WireEventPayload {
  WireTextSubmittedEvent({required this.text});
  String text;
}

class WireFocusEvent extends WireEventPayload {
  WireFocusEvent({required this.focused});
  bool focused;
}

class WireDateEvent extends WireEventPayload {
  WireDateEvent({this.startMs, this.endMs});
  int? startMs;
  int? endMs;
}

class WireImageEvent extends WireEventPayload {
  WireImageEvent({required this.loaded});
  bool loaded;
}

class WireViewEvent {
  WireViewEvent({
    required this.viewId,
    required this.generation,
    required this.revision,
    required this.eventSequence,
    required this.actionId,
    required this.payload,
  });

  String viewId;
  int generation;
  int revision;
  int eventSequence;
  String actionId;
  WireEventPayload payload;
}

class WireApplyResult {
  WireApplyResult({required this.accepted, this.errorCode, this.errorMessage});

  bool accepted;
  WireDiagnosticCode? errorCode;
  String? errorMessage;
}

class WireDiagnostic {
  WireDiagnostic({
    this.viewId,
    required this.code,
    required this.message,
    required this.platformVersion,
  });

  String? viewId;
  WireDiagnosticCode code;
  String message;
  String platformVersion;
}

/// Semantic colors of the platform, resolved for one theme (ARGB).
class WireColors {
  WireColors({
    required this.accent,
    required this.onAccent,
    required this.accentContainer,
    required this.onAccentContainer,
    required this.background,
    required this.groupedBackground,
    required this.surface,
    required this.surfaceVariant,
    required this.label,
    required this.secondaryLabel,
    required this.separator,
    required this.error,
  });

  int accent;
  int onAccent;
  int accentContainer;
  int onAccentContainer;
  int background;
  int groupedBackground;
  int surface;
  int surfaceVariant;
  int label;
  int secondaryLabel;
  int separator;
  int error;
}

@HostApi()
abstract class NativeUiHostApi {
  WireCapabilities getCapabilities();

  WireColors getColors(WireThemeContext theme);

  WireApplyResult createOrUpdateView(WireViewConfig config);

  void updateViewConstraints(
    String viewId,
    int generation,
    int revision,
    double? maxWidth,
    double? maxHeight,
  );

  void disposeView(String viewId);
}

@FlutterApi()
abstract class NativeUiFlutterApi {
  void onViewEvent(WireViewEvent event);

  void onMeasuredSizeChanged(
    String viewId,
    int generation,
    int revision,
    double width,
    double height,
  );

  void onDiagnostic(WireDiagnostic diagnostic);
}

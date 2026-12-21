/// Native Flutter UI design system library rendering SwiftUI with Apple Liquid
/// Glass on iOS and Jetpack Compose with Material 3 Expressive on Android.
library;

export 'src/bridge/native_bridge.dart' show NativePlatformBridge;
export 'src/bridge/protocol_constants.dart'
    show kNativeUiProtocolMajor, kNativeUiProtocolMinor;
export 'src/catalog/capabilities.dart'
    show
        NativeBackendKind,
        NativeCapabilities,
        NativeComponentIds,
        NativeFeatureFlags,
        NativeUiCapabilities;
export 'src/fallback/fallback_policy.dart'
    show
        AndroidCompositionMode,
        NativeDiagnostic,
        NativeDiagnosticCode,
        NativeDiagnosticsCallback,
        NativeFallbackBuilder,
        NativeFallbackContext,
        NativeFallbackReason,
        NativeRenderPolicy;
export 'src/theme/native_theme.dart'
    show
        LiquidGlassThemeData,
        NativeAndroidMotionScheme,
        NativeAndroidThemeData,
        NativeIosThemeData,
        NativeLiquidGlassVariant,
        NativeTheme,
        NativeThemeData;
export 'src/tokens/native_tokens.dart'
    show NativeButtonIconPosition, NativeFontWeight, NativeIconToken;
export 'src/widgets/actions/native_button.dart' show NativeButton;
export 'src/widgets/actions/native_button_options.dart'
    show
        NativeAndroidBorderStroke,
        NativeAndroidButtonColors,
        NativeAndroidButtonElevation,
        NativeAndroidButtonShape,
        NativeAndroidButtonSize,
        NativeAndroidButtonStyle,
        NativeAndroidButtonWidth,
        NativeButtonAndroidOptions,
        NativeButtonIosOptions,
        NativeButtonVariant,
        NativeIosButtonBorderShape,
        NativeIosButtonRepeatBehavior,
        NativeIosButtonRole,
        NativeIosButtonSizing,
        NativeIosButtonStyle,
        NativeIosControlSize,
        NativeLiquidGlassOptions,
        NativeSfSymbolRenderingMode;
export 'src/theme/native_design_tokens.dart';
export 'src/tokens/native_bar_items.dart';
export 'src/widgets/containers/native_section.dart';
export 'src/widgets/containers/native_surfaces.dart' hide wireGlass;
export 'src/widgets/foundations/native_foundations.dart';
export 'src/widgets/navigation/native_navigation.dart';
export 'src/widgets/navigation/native_scaffold.dart';
export 'src/widgets/actions/native_actions.dart' hide wireMenuItem;
export 'src/widgets/containers/native_carousel.dart';
export 'src/widgets/foundations/native_image.dart' hide wireImageSource;
export 'src/widgets/foundations/native_rich_text.dart';
export 'src/widgets/indicators/native_indicators.dart'
    hide NativeMessageSurface;
export 'src/widgets/inputs/native_text_field.dart';
export 'src/widgets/navigation/native_page_route.dart';
export 'src/widgets/overlays/native_dialogs.dart';
export 'src/widgets/overlays/native_messages.dart';
export 'src/widgets/overlays/native_sheets.dart' hide AnchoredLayout;
export 'src/widgets/selection/native_date_pickers.dart';
export 'src/widgets/selection/native_selection.dart';
export 'src/widgets/native_platform_options.dart'
    hide isIosTarget, isAndroidTarget, wireSizeFromIos;

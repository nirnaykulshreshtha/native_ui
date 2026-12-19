import 'package:flutter/foundation.dart';

import '../bridge/native_bridge.dart';
import '../bridge/protocol_constants.dart';

/// Native backend kind reported by the active platform plugin.
enum NativeBackendKind {
  /// Android Jetpack Compose backend.
  compose,

  /// iOS SwiftUI backend.
  swiftui,

  /// Deterministic test fake backend.
  fake,

  /// Target without a native backend (Desktop, Web, or headless test without mock).
  unsupported,
}

/// Well-known feature capability flags advertised by backends.
abstract final class NativeFeatureFlags {
  /// Apple Liquid Glass (`iOS 26.0+`).
  static const String liquidGlass = 'liquid_glass';

  /// `GlassButtonStyle(_ glass:)` initializer (`iOS 26.1+`).
  static const String liquidGlassStyleInit = 'liquid_glass_style_init';

  /// Android Material 3 baseline.
  static const String material3 = 'material3';

  /// Android Material 3 Expressive (`material3 1.5.0+` shapes & `MotionScheme`).
  static const String material3Expressive = 'material3_expressive';

  /// Android 12+ (`API 31+`) dynamic wallpaper color.
  static const String dynamicColor = 'dynamic_color';
}

/// Well-known component IDs advertised by backends.
abstract final class NativeComponentIds {
  /// `NativeButton` component ID.
  static const String button = 'native.button';

  /// `NativeText` component ID.
  static const String text = 'native.text';

  /// `NativeIcon` component ID.
  static const String icon = 'native.icon';

  /// `NativeDivider` component ID.
  static const String divider = 'native.divider';

  /// `NativeCard` and `NativeGlassContainer` component ID.
  static const String surface = 'native.surface';

  /// `NativeAppBar` component ID.
  static const String appBar = 'native.app_bar';

  /// `NativeNavigationBar`, `NativeTabBar`, `NativeNavigationRail` component ID.
  static const String destinations = 'native.destinations';

  /// `NativeFloatingToolbar` and `NativeBottomAppBar` component ID.
  static const String toolbar = 'native.toolbar';

  /// `NativeSection` and `NativeListTile` component ID.
  static const String listSection = 'native.list_section';

  /// `NativeSwitch`, `NativeCheckbox`, `NativeToggleButton` component ID.
  static const String toggle = 'native.toggle';

  /// `NativeChip` component ID.
  static const String chip = 'native.chip';

  /// `NativeIconButton` component ID.
  static const String iconButton = 'native.icon_button';

  /// `NativeSlider` and `NativeRangeSlider` component ID.
  static const String slider = 'native.slider';

  /// `NativeStepper` component ID.
  static const String stepper = 'native.stepper';

  /// `NativePicker`, `NativeRadioGroup`, `NativeSegmentedControl` component ID.
  static const String picker = 'native.picker';

  /// `NativeButtonGroup` component ID.
  static const String buttonGroup = 'native.button_group';

  /// `NativeMenu` and `NativeSplitButton` component ID.
  static const String menu = 'native.menu';

  /// `NativeFloatingActionButton` component ID.
  static const String fab = 'native.fab';

  /// `NativeTextField`, `NativeSearchBar`, `NativeTextEditor` component ID.
  static const String textField = 'native.text_field';

  /// Date, date range, and time picker component ID.
  static const String datePicker = 'native.date_picker';

  /// Loading and progress indicator component ID.
  static const String progress = 'native.progress';

  /// `NativeBadge` component ID.
  static const String badge = 'native.badge';

  /// `NativeBanner`, snackbar, and tooltip component ID.
  static const String banner = 'native.banner';

  /// `NativeRichText` and `NativeLink` component ID.
  static const String richText = 'native.rich_text';

  /// `NativeImage` component ID.
  static const String image = 'native.image';

  /// `NativeCarousel` component ID.
  static const String carousel = 'native.carousel';

  /// Dialog, action sheet, and context menu component ID.
  static const String dialog = 'native.dialog';

  /// Every component this version of the package can render.
  static const Set<String> all = <String>{
    button,
    text,
    icon,
    divider,
    surface,
    appBar,
    destinations,
    toolbar,
    listSection,
    toggle,
    chip,
    iconButton,
    slider,
    stepper,
    picker,
    buttonGroup,
    menu,
    fab,
    textField,
    datePicker,
    progress,
    badge,
    banner,
    richText,
    image,
    carousel,
    dialog,
  };
}

/// Runtime capabilities reported by the active platform backend.
@immutable
class NativeCapabilities {
  /// Creates capability metadata.
  const NativeCapabilities({
    required this.backend,
    required this.backendVersion,
    required this.osVersion,
    required this.engineId,
    required this.protocolMajor,
    required this.protocolMinor,
    required this.supportedComponents,
    required this.supportedFeatures,
  });

  /// Creates an unsupported descriptor when no native plugin responds.
  factory NativeCapabilities.unsupported({
    int engineId = 0,
    String osVersion = 'unsupported',
  }) {
    return NativeCapabilities(
      backend: NativeBackendKind.unsupported,
      backendVersion: 'none',
      osVersion: osVersion,
      engineId: engineId,
      protocolMajor: kNativeUiProtocolMajor,
      protocolMinor: kNativeUiProtocolMinor,
      supportedComponents: const <String>{},
      supportedFeatures: const <String>{},
    );
  }

  /// Active renderer backend.
  final NativeBackendKind backend;

  /// Renderer/toolkit version string.
  final String backendVersion;

  /// Operating system version description.
  final String osVersion;

  /// Engine identifier scoped to the current Flutter engine.
  final int engineId;

  /// Protocol major version implemented by the backend.
  final int protocolMajor;

  /// Protocol minor version implemented by the backend.
  final int protocolMinor;

  /// Supported component identifiers (e.g. [NativeComponentIds.button]).
  final Set<String> supportedComponents;

  /// Supported platform design-system feature flags.
  final Set<String> supportedFeatures;

  /// Whether this backend implements a real native or injected fake surface.
  bool get hasNativeRenderer =>
      backend == NativeBackendKind.compose ||
      backend == NativeBackendKind.swiftui ||
      backend == NativeBackendKind.fake;

  /// Whether Apple Liquid Glass (`iOS 26.0+`) is active on this device.
  bool get supportsLiquidGlass =>
      supportedFeatures.contains(NativeFeatureFlags.liquidGlass);

  /// Whether `GlassButtonStyle(_ glass:)` (`iOS 26.1+`) is available.
  bool get supportsLiquidGlassStyleInit =>
      supportedFeatures.contains(NativeFeatureFlags.liquidGlassStyleInit);

  /// Whether Material 3 Expressive (`material3 1.5.0+`) is active on Android.
  bool get supportsMaterial3Expressive =>
      supportedFeatures.contains(NativeFeatureFlags.material3Expressive);

  /// Whether Android 12+ dynamic wallpaper color is supported.
  bool get supportsDynamicColor =>
      supportedFeatures.contains(NativeFeatureFlags.dynamicColor);

  /// Whether [componentId] is supported by this backend.
  bool supportsComponent(String componentId) =>
      supportedComponents.contains(componentId);

  /// Whether backend protocol major version matches Dart's expected version.
  bool isCompatibleWithProtocol(int expectedMajor) =>
      protocolMajor == expectedMajor;
}

/// Entrypoint for discovering native design-system capabilities at runtime.
abstract final class NativeUiCapabilities {
  /// Queries the active platform backend (or injected [bridge]).
  static Future<NativeCapabilities> query({
    NativePlatformBridge? bridge,
    bool forceRefresh = false,
  }) {
    final target = bridge ?? PigeonNativeBridge.instance;
    return target.getCapabilities(forceRefresh: forceRefresh);
  }
}

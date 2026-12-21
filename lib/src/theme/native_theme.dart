import 'package:flutter/widgets.dart';

/// Liquid Glass material variant supported by Apple `iOS 26+` (`SwiftUICore.Glass`).
enum NativeLiquidGlassVariant {
  /// Standard adaptive frosted Liquid Glass (`.regular`).
  regular,

  /// High-translucency clear Liquid Glass (`.clear`).
  clear,

  /// Identity glass effect without refraction/blur (`.identity`).
  identity,
}

/// Default Apple Liquid Glass appearance configuration inherited through
/// [NativeTheme].
@immutable
class LiquidGlassThemeData {
  /// Creates Liquid Glass theme defaults.
  const LiquidGlassThemeData({
    this.variant = NativeLiquidGlassVariant.regular,
    this.tint,
    this.interactive = true,
  });

  /// Default glass variant (`.regular`, `.clear`, or `.identity`).
  final NativeLiquidGlassVariant variant;

  /// Optional glass tint color applied via `.tint(...)`.
  final Color? tint;

  /// Whether custom Liquid Glass surfaces respond interactively to touch/hover.
  final bool interactive;

  /// Returns a copy with overridden fields.
  LiquidGlassThemeData copyWith({
    NativeLiquidGlassVariant? variant,
    Color? tint,
    bool? interactive,
  }) {
    return LiquidGlassThemeData(
      variant: variant ?? this.variant,
      tint: tint ?? this.tint,
      interactive: interactive ?? this.interactive,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LiquidGlassThemeData &&
        other.variant == variant &&
        other.tint == tint &&
        other.interactive == interactive;
  }

  @override
  int get hashCode => Object.hash(variant, tint, interactive);
}

/// iOS SwiftUI theme defaults inherited through [NativeTheme].
@immutable
class NativeIosThemeData {
  /// Creates iOS native theme defaults.
  const NativeIosThemeData({this.glass = const LiquidGlassThemeData()});

  /// Default Apple Liquid Glass settings for iOS 26+ controls and surfaces.
  final LiquidGlassThemeData glass;

  /// Returns a copy with overridden fields.
  NativeIosThemeData copyWith({LiquidGlassThemeData? glass}) {
    return NativeIosThemeData(glass: glass ?? this.glass);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NativeIosThemeData && other.glass == glass;
  }

  @override
  int get hashCode => glass.hashCode;
}

/// Material 3 Expressive motion physics preset for Jetpack Compose.
enum NativeAndroidMotionScheme {
  /// Spring-based expressive physics (`MotionScheme.expressive()`).
  expressive,

  /// Standard Material 3 spring physics (`MotionScheme.standard()`).
  standard,
}

/// Android Jetpack Compose Material 3 & Material 3 Expressive theme defaults
/// inherited through [NativeTheme].
@immutable
class NativeAndroidThemeData {
  /// Creates Android Compose Material 3 Expressive theme defaults.
  const NativeAndroidThemeData({
    this.motionScheme = NativeAndroidMotionScheme.expressive,
    this.useDynamicColor = true,
    this.useExpressiveTheme = true,
    this.seedColor,
  });

  /// Motion spring scheme applied via `MaterialExpressiveTheme`.
  final NativeAndroidMotionScheme motionScheme;

  /// Whether Android 12+ (`API 31+`) devices use dynamic wallpaper colors when
  /// [seedColor] is omitted.
  final bool useDynamicColor;

  /// Whether to wrap Android views in `MaterialExpressiveTheme` (default `true`)
  /// instead of standard `MaterialTheme`.
  final bool useExpressiveTheme;

  /// Optional seed color used to derive primary/container theme roles when set.
  final Color? seedColor;

  /// Returns a copy with overridden fields.
  NativeAndroidThemeData copyWith({
    NativeAndroidMotionScheme? motionScheme,
    bool? useDynamicColor,
    bool? useExpressiveTheme,
    Color? seedColor,
  }) {
    return NativeAndroidThemeData(
      motionScheme: motionScheme ?? this.motionScheme,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      useExpressiveTheme: useExpressiveTheme ?? this.useExpressiveTheme,
      seedColor: seedColor ?? this.seedColor,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NativeAndroidThemeData &&
        other.motionScheme == motionScheme &&
        other.useDynamicColor == useDynamicColor &&
        other.useExpressiveTheme == useExpressiveTheme &&
        other.seedColor == seedColor;
  }

  @override
  int get hashCode =>
      Object.hash(motionScheme, useDynamicColor, useExpressiveTheme, seedColor);
}

/// Combined cross-platform and platform-authentic theme configuration for
/// `native_ui_kit` widgets.
@immutable
class NativeThemeData {
  /// Creates theme defaults for `native_ui_kit`.
  const NativeThemeData({
    this.brightness,
    this.accentColor,
    this.ios = const NativeIosThemeData(),
    this.android = const NativeAndroidThemeData(),
  });

  /// Optional brightness override. When `null`, follows ambient platform
  /// brightness (`MediaQuery.platformBrightnessOf`).
  final Brightness? brightness;

  /// Optional shared accent/tint color across Android and iOS.
  final Color? accentColor;

  /// iOS SwiftUI + Apple Liquid Glass defaults.
  final NativeIosThemeData ios;

  /// Android Jetpack Compose Material 3 Expressive defaults.
  final NativeAndroidThemeData android;

  /// Returns a copy with overridden fields.
  NativeThemeData copyWith({
    Brightness? brightness,
    Color? accentColor,
    NativeIosThemeData? ios,
    NativeAndroidThemeData? android,
  }) {
    return NativeThemeData(
      brightness: brightness ?? this.brightness,
      accentColor: accentColor ?? this.accentColor,
      ios: ios ?? this.ios,
      android: android ?? this.android,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NativeThemeData &&
        other.brightness == brightness &&
        other.accentColor == accentColor &&
        other.ios == ios &&
        other.android == android;
  }

  @override
  int get hashCode => Object.hash(brightness, accentColor, ios, android);
}

/// Standard Flutter [InheritedWidget] propagating [NativeThemeData] down the
/// widget tree.
class NativeTheme extends InheritedWidget {
  /// Provides [data] to descendant `native_ui_kit` widgets.
  const NativeTheme({super.key, required this.data, required super.child});

  /// Design system theme defaults for descendants.
  final NativeThemeData data;

  /// Returns the closest [NativeThemeData] from [context], or default
  /// [NativeThemeData] if no [NativeTheme] ancestor is present.
  static NativeThemeData of(BuildContext context) {
    return maybeOf(context) ?? const NativeThemeData();
  }

  /// Returns the closest [NativeThemeData] from [context], or `null` when
  /// absent.
  static NativeThemeData? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<NativeTheme>()?.data;
  }

  @override
  bool updateShouldNotify(covariant NativeTheme oldWidget) {
    return data != oldWidget.data;
  }
}

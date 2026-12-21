import 'package:flutter/foundation.dart';

import '../bridge/messages.g.dart';
import '../tokens/native_tokens.dart';
import 'actions/native_button_options.dart';
import 'foundations/native_foundations.dart' show NativeSymbolEffect;

// Options that only one platform has. A widget takes them as `ios:` or
// `android:`, and the other platform never sees them.

/// Liquid Glass button style. iOS only.
enum NativeIosGlassStyle {
  /// `.buttonStyle(.glass)`.
  glass,

  /// `.buttonStyle(.glassProminent)`.
  glassProminent,
}

/// iOS options of an icon button.
@immutable
class NativeIconButtonIosOptions {
  /// Creates the options.
  const NativeIconButtonIosOptions({this.style, this.controlSize});

  /// Draws the button with Liquid Glass, replacing the widget's style.
  final NativeIosGlassStyle? style;

  /// Button size; small when null.
  final NativeIosControlSize? controlSize;
}

/// Android options of an icon button.
@immutable
class NativeIconButtonAndroidOptions {
  /// Creates the options.
  const NativeIconButtonAndroidOptions({
    this.size = NativeAndroidButtonSize.small,
  });

  /// Material 3 Expressive size.
  final NativeAndroidButtonSize size;
}

/// iOS options of a button group.
@immutable
class NativeButtonGroupIosOptions {
  /// Creates the options.
  const NativeButtonGroupIosOptions({this.glass, this.controlSize});

  /// Glass variant, tint, and touch response (iOS 26+).
  final NativeLiquidGlassOptions? glass;

  /// Button size; small when null.
  final NativeIosControlSize? controlSize;
}

/// Android options of a button group.
@immutable
class NativeButtonGroupAndroidOptions {
  /// Creates the options.
  const NativeButtonGroupAndroidOptions({
    this.size = NativeAndroidButtonSize.small,
  });

  /// Material 3 Expressive size.
  final NativeAndroidButtonSize size;
}

/// iOS options of a menu or split button.
@immutable
class NativeMenuIosOptions {
  /// Creates the options.
  const NativeMenuIosOptions({this.style});

  /// Draws the button with Liquid Glass, replacing the widget's variant.
  final NativeIosGlassStyle? style;
}

/// iOS options of a floating toolbar.
@immutable
class NativeToolbarIosOptions {
  /// Creates the options.
  const NativeToolbarIosOptions({this.glass});

  /// Glass variant, tint, and touch response (iOS 26+).
  final NativeLiquidGlassOptions? glass;
}

/// Android options of a floating toolbar.
@immutable
class NativeToolbarAndroidOptions {
  /// Creates the options.
  const NativeToolbarAndroidOptions({this.vibrant = false});

  /// Uses the vibrant Expressive color set.
  final bool vibrant;
}

/// iOS options of a popover.
@immutable
class NativePopoverIosOptions {
  /// Creates the options.
  const NativePopoverIosOptions({this.glass});

  /// Glass of the popover surface (iOS 26+).
  final NativeLiquidGlassOptions? glass;
}

/// Android options of a switch.
@immutable
class NativeSwitchAndroidOptions {
  /// Creates the options.
  const NativeSwitchAndroidOptions({this.thumbIcon});

  /// Icon inside the thumb while on.
  final NativeIconToken? thumbIcon;
}

/// Android options of a chip.
@immutable
class NativeChipAndroidOptions {
  /// Creates the options.
  const NativeChipAndroidOptions({this.elevated = false});

  /// Raised style.
  final bool elevated;
}

/// Android options of a progress indicator.
@immutable
class NativeProgressAndroidOptions {
  /// Creates the options.
  const NativeProgressAndroidOptions({this.wavy = false});

  /// Expressive wavy shape.
  final bool wavy;
}

/// Android options of a tab bar.
@immutable
class NativeTabBarAndroidOptions {
  /// Creates the options.
  const NativeTabBarAndroidOptions({this.scrollable = false});

  /// Whether tabs scroll instead of sharing the width.
  final bool scrollable;
}

/// Android options of a navigation bar.
@immutable
class NativeNavigationBarAndroidOptions {
  /// Creates the options.
  const NativeNavigationBarAndroidOptions({this.showLabels = true});

  /// Whether unselected destinations show labels.
  final bool showLabels;
}

/// Android options of a dialog.
@immutable
class NativeDialogAndroidOptions {
  /// Creates the options.
  const NativeDialogAndroidOptions({this.icon});

  /// Icon above the title.
  final NativeIconToken? icon;
}

/// iOS options of an icon: SF Symbol styling.
@immutable
class NativeIconIosOptions {
  /// Creates the options.
  const NativeIconIosOptions({
    this.renderingMode,
    this.weight,
    this.effect = NativeSymbolEffect.none,
  });

  /// SF Symbol rendering mode.
  final NativeSfSymbolRenderingMode? renderingMode;

  /// SF Symbol weight.
  final NativeFontWeight? weight;

  /// Looping animation (iOS 17+).
  final NativeSymbolEffect effect;
}

/// iOS options of a picker.
@immutable
class NativePickerIosOptions {
  /// Creates the options.
  const NativePickerIosOptions({this.wheel = false});

  /// Shows a spinning wheel instead of the widget's style.
  final bool wheel;
}

/// iOS options of a date or time picker.
@immutable
class NativeDatePickerIosOptions {
  /// Creates the options.
  const NativeDatePickerIosOptions({this.wheel = false});

  /// Shows spinning wheels instead of the widget's style.
  final bool wheel;
}

/// Android options of a date or time picker.
@immutable
class NativeDatePickerAndroidOptions {
  /// Creates the options.
  const NativeDatePickerAndroidOptions({this.textInput = false});

  /// Types the value in a field instead of the widget's style.
  final bool textInput;
}

/// Whether iOS options apply.
bool get isIosTarget => defaultTargetPlatform == TargetPlatform.iOS;

/// Whether Android options apply.
bool get isAndroidTarget => defaultTargetPlatform == TargetPlatform.android;

/// The size field both platforms read, from the iOS control size.
WireAndroidButtonSize wireSizeFromIos(NativeIosControlSize? size) =>
    switch (size) {
      NativeIosControlSize.mini => WireAndroidButtonSize.extraSmall,
      NativeIosControlSize.regular => WireAndroidButtonSize.medium,
      NativeIosControlSize.large => WireAndroidButtonSize.large,
      NativeIosControlSize.extraLarge => WireAndroidButtonSize.extraLarge,
      NativeIosControlSize.small || null => WireAndroidButtonSize.small,
    };

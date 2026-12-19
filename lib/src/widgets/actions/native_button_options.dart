import 'package:flutter/widgets.dart';

import '../../fallback/fallback_policy.dart';
import '../../theme/native_theme.dart';
import '../../tokens/native_tokens.dart';

/// Cross-platform semantic visual variant for `NativeButton`.
enum NativeButtonVariant {
  /// Platform automatic default button styling.
  automatic,

  /// High-emphasis filled/prominent button.
  filled,

  /// Medium-emphasis tonal button.
  tonal,

  /// Elevated button surface.
  elevated,

  /// Bordered / outlined button.
  outlined,

  /// Low-emphasis borderless text button.
  text,

  /// Liquid Glass button on iOS 26+ (`.glass`), tonal/surface button on Android.
  glass,

  /// Prominent Liquid Glass button on iOS 26+ (`.glassProminent`), filled
  /// prominent button on Android.
  glassProminent,
}

/// SwiftUI `PrimitiveButtonStyle` options for iOS.
enum NativeIosButtonStyle {
  /// `.buttonStyle(.automatic)`
  automatic,

  /// `.buttonStyle(.plain)`
  plain,

  /// `.buttonStyle(.borderless)`
  borderless,

  /// `.buttonStyle(.bordered)`
  bordered,

  /// `.buttonStyle(.borderedProminent)`
  borderedProminent,

  /// `.buttonStyle(.glass)` (or `.glass(glass)` on iOS 26.1+ when `glass` is
  /// supplied), falling back to `.bordered` on iOS 15–25.
  glass,

  /// `.buttonStyle(.glassProminent)` on iOS 26+, falling back to
  /// `.borderedProminent` on iOS 15–25.
  glassProminent,

  /// Custom Liquid Glass surface using `.buttonStyle(.plain)` + `.glassEffect(...)`
  /// on iOS 26+ (`Glass.regular` / `.clear` / `.identity`, custom tint,
  /// `.interactive`, custom shape/radius), falling back to native SwiftUI
  /// material on iOS 15–25.
  customGlass,
}

/// SwiftUI `ButtonRole` options on iOS.
enum NativeIosButtonRole {
  /// Standard neutral action (`role: nil`).
  standard,

  /// Destructive role (`ButtonRole.destructive`).
  destructive,

  /// Cancel role (`ButtonRole.cancel`).
  cancel,

  /// Confirm role (`ButtonRole.confirm`, iOS 26.0+).
  confirm,

  /// Close role (`ButtonRole.close`, iOS 26.0+).
  close,
}

/// SwiftUI `ButtonBorderShape` options on iOS.
enum NativeIosButtonBorderShape {
  /// `.buttonBorderShape(.automatic)`
  automatic,

  /// `.buttonBorderShape(.capsule)`
  capsule,

  /// `.buttonBorderShape(.circle)` (`iOS 17+`)
  circle,

  /// `.buttonBorderShape(.roundedRectangle)` or `.roundedRectangle(radius:)`.
  roundedRectangle,
}

/// SwiftUI `ControlSize` options on iOS.
enum NativeIosControlSize {
  /// `.controlSize(.mini)`
  mini,

  /// `.controlSize(.small)`
  small,

  /// `.controlSize(.regular)`
  regular,

  /// `.controlSize(.large)`
  large,

  /// `.controlSize(.extraLarge)` (`iOS 17+`)
  extraLarge,
}

/// SwiftUI `ButtonSizing` options on iOS (`iOS 26+`).
enum NativeIosButtonSizing {
  /// `.buttonSizing(.automatic)`
  automatic,

  /// `.buttonSizing(.fitted)`
  fitted,

  /// `.buttonSizing(.flexible)` (stretches across available horizontal width).
  flexible,
}

/// SwiftUI `ButtonRepeatBehavior` options on iOS (`iOS 17+`).
enum NativeIosButtonRepeatBehavior {
  /// `.buttonRepeatBehavior(.automatic)`
  automatic,

  /// `.buttonRepeatBehavior(.enabled)` (repeats action while held down).
  enabled,

  /// `.buttonRepeatBehavior(.disabled)`
  disabled,
}

/// SwiftUI `SymbolRenderingMode` for SF Symbol icons inside an iOS button.
enum NativeSfSymbolRenderingMode {
  /// `.symbolRenderingMode(.monochrome)`
  monochrome,

  /// `.symbolRenderingMode(.hierarchical)`
  hierarchical,

  /// `.symbolRenderingMode(.palette)`
  palette,

  /// `.symbolRenderingMode(.multicolor)`
  multicolor,
}

/// Per-button Apple Liquid Glass customization on iOS (`iOS 26+`).
@immutable
class NativeLiquidGlassOptions {
  /// Creates Liquid Glass configuration for a button.
  const NativeLiquidGlassOptions({
    this.variant = NativeLiquidGlassVariant.regular,
    this.tint,
    this.interactive = true,
  });

  /// Glass material variant (`.regular`, `.clear`, or `.identity`).
  final NativeLiquidGlassVariant variant;

  /// Optional glass tint applied via `Glass.tint(...)`.
  final Color? tint;

  /// Whether touch/pointer interactions animate fluidly via `Glass.interactive(...)`.
  final bool interactive;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NativeLiquidGlassOptions &&
        other.variant == variant &&
        other.tint == tint &&
        other.interactive == interactive;
  }

  @override
  int get hashCode => Object.hash(variant, tint, interactive);
}

/// Complete SwiftUI & Apple Liquid Glass options for `NativeButton` on iOS.
@immutable
class NativeButtonIosOptions {
  /// Creates iOS SwiftUI + Liquid Glass options for `NativeButton`.
  const NativeButtonIosOptions({
    this.style,
    this.glass,
    this.role,
    this.borderShape,
    this.cornerRadius,
    this.controlSize,
    this.sizing,
    this.repeatBehavior,
    this.tint,
    this.foregroundColor,
    this.fontSize,
    this.fontWeight,
    this.maxLines,
    this.symbolRenderingMode,
    this.iconSize,
    this.contentPadding,
    this.disableAnimations,
  }) : assert(
         cornerRadius == null || cornerRadius >= 0,
         'cornerRadius must be non-negative',
       ),
       assert(fontSize == null || fontSize > 0, 'fontSize must be positive'),
       assert(maxLines == null || maxLines > 0, 'maxLines must be positive'),
       assert(iconSize == null || iconSize > 0, 'iconSize must be positive');

  /// Explicit SwiftUI `PrimitiveButtonStyle` (including `.glass`,
  /// `.glassProminent`, and `.customGlass`).
  final NativeIosButtonStyle? style;

  /// Explicit `Glass` configuration (`.regular`/`.clear`/`.identity`, `.tint`,
  /// `.interactive`) applied for `customGlass` (iOS 26.0+) and `.glass(glass)`
  /// (iOS 26.1+).
  final NativeLiquidGlassOptions? glass;

  /// Semantic SwiftUI `ButtonRole` (including iOS 26 `.confirm` and `.close`).
  final NativeIosButtonRole? role;

  /// SwiftUI `.buttonBorderShape(...)` shape.
  final NativeIosButtonBorderShape? borderShape;

  /// Corner radius in points when [borderShape] is
  /// [NativeIosButtonBorderShape.roundedRectangle] or [style] is `customGlass`.
  final double? cornerRadius;

  /// SwiftUI `.controlSize(...)`.
  final NativeIosControlSize? controlSize;

  /// SwiftUI `.buttonSizing(...)` (`iOS 26+`).
  final NativeIosButtonSizing? sizing;

  /// SwiftUI `.buttonRepeatBehavior(...)` (`iOS 17+`).
  final NativeIosButtonRepeatBehavior? repeatBehavior;

  /// SwiftUI `.tint(...)` override for the button.
  final Color? tint;

  /// Explicit label/icon `.foregroundStyle(...)` override.
  final Color? foregroundColor;

  /// Optional explicit label font size in points.
  final double? fontSize;

  /// Optional label font weight.
  final NativeFontWeight? fontWeight;

  /// Optional `.lineLimit(...)` on the button label.
  final int? maxLines;

  /// SF Symbol rendering mode when `NativeButton.icon` is provided.
  final NativeSfSymbolRenderingMode? symbolRenderingMode;

  /// Optional explicit icon point size.
  final double? iconSize;

  /// Optional custom label padding inside the button.
  final EdgeInsetsGeometry? contentPadding;

  /// Explicitly disables button animations for this instance.
  final bool? disableAnimations;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NativeButtonIosOptions &&
        other.style == style &&
        other.glass == glass &&
        other.role == role &&
        other.borderShape == borderShape &&
        other.cornerRadius == cornerRadius &&
        other.controlSize == controlSize &&
        other.sizing == sizing &&
        other.repeatBehavior == repeatBehavior &&
        other.tint == tint &&
        other.foregroundColor == foregroundColor &&
        other.fontSize == fontSize &&
        other.fontWeight == fontWeight &&
        other.maxLines == maxLines &&
        other.symbolRenderingMode == symbolRenderingMode &&
        other.iconSize == iconSize &&
        other.contentPadding == contentPadding &&
        other.disableAnimations == disableAnimations;
  }

  @override
  int get hashCode => Object.hash(
    style,
    glass,
    role,
    borderShape,
    cornerRadius,
    controlSize,
    sizing,
    repeatBehavior,
    tint,
    foregroundColor,
    fontSize,
    fontWeight,
    maxLines,
    symbolRenderingMode,
    iconSize,
    contentPadding,
    disableAnimations,
  );
}

/// Jetpack Compose Material 3 button composable variant.
enum NativeAndroidButtonStyle {
  /// Compose `Button` (filled).
  filled,

  /// Compose `FilledTonalButton`.
  tonal,

  /// Compose `ElevatedButton`.
  elevated,

  /// Compose `OutlinedButton`.
  outlined,

  /// Compose `TextButton`.
  text,
}

/// Material 3 Expressive 5-tier button sizing scale (`ButtonDefaults` in
/// `material3:1.5.0`).
enum NativeAndroidButtonSize {
  /// `ButtonDefaults.ExtraSmallContainerHeight` (32.dp)
  extraSmall,

  /// `ButtonDefaults.MinHeight` (40.dp)
  small,

  /// `ButtonDefaults.MediumContainerHeight` (56.dp)
  medium,

  /// `ButtonDefaults.LargeContainerHeight` (96.dp)
  large,

  /// `ButtonDefaults.ExtraLargeContainerHeight` (136.dp)
  extraLarge,
}

/// Shape configuration for Android Compose buttons (including Material 3
/// Expressive `ButtonShapes` rest/pressed morphing).
enum NativeAndroidButtonShape {
  /// Uses Material 3 Expressive defaults (`ButtonDefaults.shapesFor(...)`).
  automatic,

  /// Used for `pressedShape` to disable shape morphing on press.
  none,

  /// Capsule / `CircleShape` (full pill).
  pill,

  /// `ButtonDefaults.squareShape` (Material 3 Expressive square corner tokens).
  square,

  /// `RoundedCornerShape(cornerRadius.dp)`.
  rounded,

  /// `CutCornerShape(cornerRadius.dp)`.
  cut,
}

/// Horizontal width policy for Android Compose buttons.
enum NativeAndroidButtonWidth {
  /// Shrink-wrap to natural Compose content width (`wrapContentWidth`).
  wrapContent,

  /// Expand to parent `maxWidth` (`fillMaxWidth()`).
  fillMaxWidth,
}

/// Maps 1:1 to Jetpack Compose `ButtonColors`.
@immutable
class NativeAndroidButtonColors {
  /// Creates explicit `ButtonColors` overrides.
  const NativeAndroidButtonColors({
    this.containerColor,
    this.contentColor,
    this.disabledContainerColor,
    this.disabledContentColor,
  });

  /// Container color when enabled.
  final Color? containerColor;

  /// Label & icon color when enabled.
  final Color? contentColor;

  /// Container color when disabled.
  final Color? disabledContainerColor;

  /// Label & icon color when disabled.
  final Color? disabledContentColor;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NativeAndroidButtonColors &&
        other.containerColor == containerColor &&
        other.contentColor == contentColor &&
        other.disabledContainerColor == disabledContainerColor &&
        other.disabledContentColor == disabledContentColor;
  }

  @override
  int get hashCode => Object.hash(
    containerColor,
    contentColor,
    disabledContainerColor,
    disabledContentColor,
  );
}

/// Maps 1:1 to Jetpack Compose `ButtonElevation`.
@immutable
class NativeAndroidButtonElevation {
  /// Creates explicit `ButtonElevation` overrides (in dp).
  const NativeAndroidButtonElevation({
    this.defaultElevation,
    this.pressedElevation,
    this.focusedElevation,
    this.hoveredElevation,
    this.disabledElevation,
  }) : assert(
         defaultElevation == null || defaultElevation >= 0,
         'defaultElevation must be non-negative',
       ),
       assert(
         pressedElevation == null || pressedElevation >= 0,
         'pressedElevation must be non-negative',
       ),
       assert(
         focusedElevation == null || focusedElevation >= 0,
         'focusedElevation must be non-negative',
       ),
       assert(
         hoveredElevation == null || hoveredElevation >= 0,
         'hoveredElevation must be non-negative',
       ),
       assert(
         disabledElevation == null || disabledElevation >= 0,
         'disabledElevation must be non-negative',
       );

  /// Resting shadow elevation in dp.
  final double? defaultElevation;

  /// Elevation when pressed in dp.
  final double? pressedElevation;

  /// Elevation when focused in dp.
  final double? focusedElevation;

  /// Elevation when hovered in dp.
  final double? hoveredElevation;

  /// Elevation when disabled in dp.
  final double? disabledElevation;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NativeAndroidButtonElevation &&
        other.defaultElevation == defaultElevation &&
        other.pressedElevation == pressedElevation &&
        other.focusedElevation == focusedElevation &&
        other.hoveredElevation == hoveredElevation &&
        other.disabledElevation == disabledElevation;
  }

  @override
  int get hashCode => Object.hash(
    defaultElevation,
    pressedElevation,
    focusedElevation,
    hoveredElevation,
    disabledElevation,
  );
}

/// Maps 1:1 to Jetpack Compose `BorderStroke`.
@immutable
class NativeAndroidBorderStroke {
  /// Creates an explicit border stroke with [width] (dp) and [color].
  const NativeAndroidBorderStroke({this.width = 1.0, required this.color})
    : assert(width >= 0, 'width must be non-negative');

  /// Stroke width in dp.
  final double width;

  /// Stroke color.
  final Color color;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NativeAndroidBorderStroke &&
        other.width == width &&
        other.color == color;
  }

  @override
  int get hashCode => Object.hash(width, color);
}

/// Complete Jetpack Compose Material 3 & Material 3 Expressive options for
/// `NativeButton` on Android.
@immutable
class NativeButtonAndroidOptions {
  /// Creates Android Compose Material 3 + Expressive button options.
  const NativeButtonAndroidOptions({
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
    this.compositionMode = AndroidCompositionMode.surfaceHybrid,
  }) : assert(
         cornerRadius == null || cornerRadius >= 0,
         'cornerRadius must be non-negative',
       ),
       assert(
         pressedCornerRadius == null || pressedCornerRadius >= 0,
         'pressedCornerRadius must be non-negative',
       ),
       assert(iconSize == null || iconSize > 0, 'iconSize must be positive'),
       assert(
         iconSpacing == null || iconSpacing >= 0,
         'iconSpacing must be non-negative',
       ),
       assert(fontSize == null || fontSize > 0, 'fontSize must be positive'),
       assert(maxLines == null || maxLines > 0, 'maxLines must be positive');

  /// Compose Material 3 button composable variant.
  final NativeAndroidButtonStyle? style;

  /// Material 3 Expressive size tier (`extraSmall` through `extraLarge`).
  final NativeAndroidButtonSize? size;

  /// Resting container shape (`pill`, `square`, `rounded`, `cut`, `automatic`).
  final NativeAndroidButtonShape? shape;

  /// Corner radius in dp when [shape] is `rounded` or `cut`.
  final double? cornerRadius;

  /// Expressive pressed-state shape (`ButtonShapes.pressedShape`). Defaults to
  /// Material 3 Expressive morphing (`automatic`), or set `none` to disable.
  final NativeAndroidButtonShape? pressedShape;

  /// Corner radius in dp when [pressedShape] is `rounded` or `cut`.
  final double? pressedCornerRadius;

  /// Overrides `MaterialExpressiveTheme`'s `MotionScheme` (`expressive` /
  /// `standard`) for this button.
  final NativeAndroidMotionScheme? motionScheme;

  /// Explicit `ButtonColors` override.
  final NativeAndroidButtonColors? colors;

  /// Explicit `ButtonElevation` override.
  final NativeAndroidButtonElevation? elevation;

  /// Explicit `BorderStroke` override.
  final NativeAndroidBorderStroke? border;

  /// Explicit `PaddingValues` content padding override (in dp).
  final EdgeInsetsGeometry? contentPadding;

  /// Horizontal sizing policy (`wrapContent` or `fillMaxWidth`).
  final NativeAndroidButtonWidth? widthSizing;

  /// Explicit icon size in dp (overrides `ButtonDefaults.iconSizeFor`).
  final double? iconSize;

  /// Explicit spacing between icon and label in dp (overrides
  /// `ButtonDefaults.iconSpacingFor`).
  final double? iconSpacing;

  /// Explicit label font size in sp.
  final double? fontSize;

  /// Explicit label font weight.
  final NativeFontWeight? fontWeight;

  /// Maximum label lines before ellipsis overflow.
  final int? maxLines;

  /// Whether button label text wraps across soft line breaks.
  final bool? softWrap;

  /// Overrides theme `useDynamicColor` for this button.
  final bool? useDynamicColor;

  /// Flutter `AndroidViewSurface` composition mode (`surfaceHybrid` default).
  final AndroidCompositionMode compositionMode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NativeButtonAndroidOptions &&
        other.style == style &&
        other.size == size &&
        other.shape == shape &&
        other.cornerRadius == cornerRadius &&
        other.pressedShape == pressedShape &&
        other.pressedCornerRadius == pressedCornerRadius &&
        other.motionScheme == motionScheme &&
        other.colors == colors &&
        other.elevation == elevation &&
        other.border == border &&
        other.contentPadding == contentPadding &&
        other.widthSizing == widthSizing &&
        other.iconSize == iconSize &&
        other.iconSpacing == iconSpacing &&
        other.fontSize == fontSize &&
        other.fontWeight == fontWeight &&
        other.maxLines == maxLines &&
        other.softWrap == softWrap &&
        other.useDynamicColor == useDynamicColor &&
        other.compositionMode == compositionMode;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
    style,
    size,
    shape,
    cornerRadius,
    pressedShape,
    pressedCornerRadius,
    motionScheme,
    colors,
    elevation,
    border,
    contentPadding,
    widthSizing,
    iconSize,
    iconSpacing,
    fontSize,
    fontWeight,
    maxLines,
    softWrap,
    useDynamicColor,
    compositionMode,
  ]);
}

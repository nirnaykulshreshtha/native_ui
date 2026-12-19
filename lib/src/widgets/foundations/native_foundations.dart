import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../bridge/wire_mapper.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../tokens/native_tokens.dart';
import '../actions/native_button_options.dart';

/// Semantic text role mapped to SwiftUI text styles and the Material 3 scale.
enum NativeTextRole {
  /// `.largeTitle` / `displaySmall`.
  display,

  /// `.title` / `headlineMedium`.
  headline,

  /// `.headline` / `titleLarge`.
  title,

  /// `.body` / `bodyLarge`.
  body,

  /// `.subheadline` / `labelLarge`.
  label,

  /// `.caption` / `bodySmall`.
  caption,
}

/// Text drawn with the platform's own typography.
///
/// Every instance is a platform view. Prefer Flutter's [Text] in long lists.
class NativeText extends NativeComponentWidget {
  /// Creates native text.
  const NativeText(
    this.text, {
    super.key,
    this.role = NativeTextRole.body,
    this.align = TextAlign.start,
    this.color,
    this.fontSize,
    this.fontWeight,
    this.emphasized = false,
    this.maxLines,
    this.isHeading = false,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Text to display.
  final String text;

  /// Semantic role.
  final NativeTextRole role;

  /// Alignment: start, center, or end. Other values behave like start.
  final TextAlign align;

  /// Color override.
  final Color? color;

  /// Size override in logical pixels; still scales with the user's font size.
  final double? fontSize;

  /// Weight override.
  final NativeFontWeight? fontWeight;

  /// Uses the Material 3 Expressive emphasized style, or bold on iOS.
  final bool emphasized;

  /// Maximum number of lines.
  final int? maxLines;

  /// Whether assistive technology treats this as a heading.
  final bool isHeading;

  double get _estimatedFontSize =>
      fontSize ??
      switch (role) {
        NativeTextRole.display => 34,
        NativeTextRole.headline => 28,
        NativeTextRole.title => 20,
        NativeTextRole.body => 17,
        NativeTextRole.label => 15,
        NativeTextRole.caption => 12,
      };

  @override
  Widget build(BuildContext context) {
    return host(
      componentId: NativeComponentIds.text,
      props: WireTextProps(
        text: text,
        role: WireTextRole.values.byName(role.name),
        align: switch (align) {
          TextAlign.center => WireTextAlign.center,
          TextAlign.end => WireTextAlign.end,
          _ => WireTextAlign.start,
        },
        emphasized: emphasized,
        isHeading: isHeading,
        colorArgb: color?.toARGB32(),
        fontSize: fontSize,
        fontWeight: fontWeight == null
            ? null
            : WireMapper.mapFontWeight(fontWeight!),
        maxLines: maxLines,
      ),
      stretchWidth: true,
      estimateSize: (scale) => Size(
        (text.length * _estimatedFontSize * 0.55 * scale).clamp(8, 360),
        _estimatedFontSize * 1.3 * scale,
      ),
      fallback: (_) => Text(
        text,
        textAlign: align,
        maxLines: maxLines,
        style: TextStyle(fontSize: _estimatedFontSize, color: color),
      ),
    );
  }
}

/// Looping SF Symbol animation of a [NativeIcon] on iOS 17 and later.
///
/// It stays still with Reduce Motion, on older iOS versions, and on Android.
enum NativeSymbolEffect {
  /// No animation.
  none,

  /// Fades in and out.
  pulse,

  /// Lights up the symbol's layers in turn.
  variableColor,

  /// Bounces now and then (iOS 18+, pulses on iOS 17).
  bounce,
}

/// SF Symbol on iOS, Material icon on Android.
class NativeIcon extends NativeComponentWidget {
  /// Creates a native icon.
  const NativeIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.symbolRenderingMode,
    this.symbolWeight,
    this.symbolEffect = NativeSymbolEffect.none,
    this.semanticLabel,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Semantic icon.
  final NativeIconToken icon;

  /// Icon size in logical pixels.
  final double size;

  /// Color override.
  final Color? color;

  /// SF Symbol rendering mode (iOS).
  final NativeSfSymbolRenderingMode? symbolRenderingMode;

  /// SF Symbol weight (iOS).
  final NativeFontWeight? symbolWeight;

  /// Looping animation (iOS 17+).
  final NativeSymbolEffect symbolEffect;

  /// Accessibility label. Without one the icon is decorative.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return host(
      componentId: NativeComponentIds.icon,
      semanticLabel: semanticLabel,
      props: WireIconProps(
        icon: WireMapper.mapIcon(icon),
        size: size,
        colorArgb: color?.toARGB32(),
        symbolRenderingMode: symbolRenderingMode == null
            ? null
            : WireSfSymbolRenderingMode.values.byName(
                symbolRenderingMode!.name,
              ),
        symbolWeight: symbolWeight == null
            ? null
            : WireMapper.mapFontWeight(symbolWeight!),
        effect: WireSymbolEffect.values.byName(symbolEffect.name),
      ),
      estimateSize: (_) => Size.square(size),
      fallback: (_) => Semantics(
        label: semanticLabel,
        child: SizedBox.square(dimension: size),
      ),
    );
  }
}

/// System separator line.
class NativeDivider extends NativeComponentWidget {
  /// Creates a horizontal divider.
  const NativeDivider({
    super.key,
    this.thickness,
    this.color,
    super.testId,
    super.policy,
    super.onDiagnostics,
  }) : vertical = false;

  /// Creates a vertical divider. Its parent must bound the height.
  const NativeDivider.vertical({
    super.key,
    this.thickness,
    this.color,
    super.testId,
    super.policy,
    super.onDiagnostics,
  }) : vertical = true;

  /// Whether the line is vertical.
  final bool vertical;

  /// Line thickness; the platform default when null.
  final double? thickness;

  /// Line color; the platform default when null.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final extent = thickness ?? 1;
    final line = host(
      componentId: NativeComponentIds.divider,
      props: WireDividerProps(
        vertical: vertical,
        thickness: thickness,
        colorArgb: color?.toARGB32(),
      ),
      fillWidth: !vertical,
      fillHeight: vertical,
      estimateSize: (_) => Size(extent, extent),
      fallback: (_) => ColoredBox(color: color ?? const Color(0x338E8E93)),
    );
    return vertical
        ? SizedBox(width: extent, height: double.infinity, child: line)
        : SizedBox(height: extent, child: line);
  }
}

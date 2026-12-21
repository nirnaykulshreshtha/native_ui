import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../theme/native_theme.dart';
import '../actions/native_button_options.dart';
import '../native_platform_options.dart';

/// Visual style of a [NativeCard].
enum NativeCardStyle {
  /// Filled surface.
  filled,

  /// Raised surface with a shadow.
  elevated,

  /// Surface with an outline.
  outlined,
}

/// Flutter [child] on top of a natively drawn card surface.
class NativeCard extends NativeComponentWidget {
  /// Creates a card.
  const NativeCard({
    super.key,
    required this.child,
    this.style = NativeCardStyle.filled,
    this.padding = const EdgeInsets.all(16),
    this.cornerRadius,
    this.color,
    this.elevation,
    this.onTap,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Any Flutter content.
  final Widget child;

  /// Surface style.
  final NativeCardStyle style;

  /// Space around [child].
  final EdgeInsetsGeometry padding;

  /// Corner radius; the platform default when null.
  final double? cornerRadius;

  /// Surface color override.
  final Color? color;

  /// Elevation for [NativeCardStyle.elevated].
  final double? elevation;

  /// Called when the card is tapped. Flutter handles the tap, so there is no
  /// native ripple.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final surface = host(
      componentId: NativeComponentIds.surface,
      props: WireSurfaceProps(
        style: WireSurfaceStyle.values.byName(style.name),
        cornerRadius: cornerRadius,
        colorArgb: color?.toARGB32(),
        elevation: elevation,
      ),
      fillWidth: true,
      fillHeight: true,
      estimateSize: (_) => const Size(48, 48),
      fallback: (_) => _fallbackSurface(color, cornerRadius ?? 12),
    );
    return _layer(surface, padding, child, onTap);
  }
}

/// Flutter [child] on top of an Apple Liquid Glass surface. iOS only.
///
/// iOS 26 and later draw glass, and earlier versions a system material.
/// Android has no glass, so there it lays out [child] with [padding] and draws
/// nothing behind it. Use [NativeCard] for an Android surface.
class NativeGlassContainer extends NativeComponentWidget {
  /// Creates a glass container.
  const NativeGlassContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.cornerRadius = 24,
    this.glass,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Any Flutter content.
  final Widget child;

  /// Space around [child].
  final EdgeInsetsGeometry padding;

  /// Corner radius of the glass shape.
  final double cornerRadius;

  /// Glass variant, tint, and touch response; from [NativeTheme] when null.
  final NativeLiquidGlassOptions? glass;

  @override
  Widget build(BuildContext context) {
    if (isAndroidTarget) return Padding(padding: padding, child: child);
    final surface = host(
      componentId: NativeComponentIds.surface,
      props: WireSurfaceProps(
        style: WireSurfaceStyle.glass,
        cornerRadius: cornerRadius,
        glass: wireGlass(glass),
      ),
      fillWidth: true,
      fillHeight: true,
      estimateSize: (_) => const Size(48, 48),
      fallback: (_) => _fallbackSurface(glass?.tint, cornerRadius),
    );
    return _layer(surface, padding, child, null);
  }
}

/// Maps glass options to their wire form.
WireLiquidGlassConfig? wireGlass(NativeLiquidGlassOptions? glass) =>
    glass == null
    ? null
    : WireLiquidGlassConfig(
        variant: WireLiquidGlassVariant.values.byName(glass.variant.name),
        tintArgb: glass.tint?.toARGB32(),
        interactive: glass.interactive,
      );

Widget _fallbackSurface(Color? color, double radius) => DecoratedBox(
  decoration: BoxDecoration(
    color: color ?? const Color(0x1F8E8E93),
    borderRadius: BorderRadius.circular(radius),
  ),
);

Widget _layer(
  Widget surface,
  EdgeInsetsGeometry padding,
  Widget child,
  VoidCallback? onTap,
) {
  final content = Stack(
    children: <Widget>[
      Positioned.fill(child: surface),
      Padding(padding: padding, child: child),
    ],
  );
  if (onTap == null) return content;
  return Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: content,
    ),
  );
}

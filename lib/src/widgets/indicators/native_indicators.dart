import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../tokens/native_tokens.dart';
import '../native_platform_options.dart';

abstract class _NativeProgress extends NativeComponentWidget {
  const _NativeProgress({
    super.key,
    this.color,
    this.trackColor,
    this.semanticLabel,
    super.testId,
    super.policy,
  });

  /// Indicator color.
  final Color? color;

  /// Track or container color.
  final Color? trackColor;

  /// Accessibility label.
  final String? semanticLabel;

  Widget _build(
    WireProgressKind kind, {
    double? value,
    bool wavy = false,
    double? size,
    required Size estimate,
  }) => host(
    componentId: NativeComponentIds.progress,
    semanticLabel: semanticLabel,
    props: WireProgressProps(
      kind: kind,
      value: value?.clamp(0, 1),
      wavy: wavy,
      colorArgb: color?.toARGB32(),
      trackArgb: trackColor?.toARGB32(),
      size: size,
    ),
    fillWidth: kind == WireProgressKind.linear,
    estimateSize: (_) => estimate,
    fallback: (_) => Semantics(
      label: semanticLabel,
      value: value == null ? null : '${(value * 100).round()}%',
      child: SizedBox.fromSize(size: estimate),
    ),
  );
}

/// Short wait: Material 3 Expressive morphing `LoadingIndicator`, the system
/// spinner on iOS.
class NativeLoadingIndicator extends _NativeProgress {
  /// Creates a loading indicator.
  const NativeLoadingIndicator({
    super.key,
    super.color,
    this.size = 48,
    super.semanticLabel,
    super.testId,
    super.policy,
  });

  /// Size in logical pixels.
  final double size;

  @override
  Widget build(BuildContext context) =>
      _build(WireProgressKind.loading, size: size, estimate: Size.square(size));
}

/// [NativeLoadingIndicator] on a container, for use over content.
class NativeContainedLoadingIndicator extends _NativeProgress {
  /// Creates a contained loading indicator.
  const NativeContainedLoadingIndicator({
    super.key,
    super.color,
    super.trackColor,
    this.size = 48,
    super.semanticLabel,
    super.testId,
    super.policy,
  });

  /// Size in logical pixels.
  final double size;

  @override
  Widget build(BuildContext context) => _build(
    WireProgressKind.containedLoading,
    size: size,
    estimate: Size.square(size),
  );
}

/// Progress bar or ring. A null [value] shows ongoing activity.
class NativeProgressIndicator extends _NativeProgress {
  /// Creates a progress bar.
  const NativeProgressIndicator.linear({
    super.key,
    this.value,
    this.android,
    super.color,
    super.trackColor,
    super.semanticLabel,
    super.testId,
    super.policy,
  }) : _kind = WireProgressKind.linear;

  /// Creates a progress ring.
  const NativeProgressIndicator.circular({
    super.key,
    this.value,
    this.android,
    super.color,
    super.trackColor,
    super.semanticLabel,
    super.testId,
    super.policy,
  }) : _kind = WireProgressKind.circular;

  final WireProgressKind _kind;

  /// Progress from 0 to 1, or null.
  final double? value;

  /// Wavy shape on Android.
  final NativeProgressAndroidOptions? android;

  @override
  Widget build(BuildContext context) => _build(
    _kind,
    value: value,
    wavy: isAndroidTarget && (android?.wavy ?? false),
    estimate: _kind == WireProgressKind.linear
        ? const Size(320, 10)
        : const Size.square(48),
  );
}

/// Small count or dot.
class NativeBadge extends NativeComponentWidget {
  /// Creates a badge. Without a [label] it is a dot.
  const NativeBadge({
    super.key,
    this.label,
    this.color,
    this.semanticLabel,
    super.testId,
    super.policy,
  });

  /// Short text.
  final String? label;

  /// Background color.
  final Color? color;

  /// Accessibility label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => host(
    componentId: NativeComponentIds.badge,
    semanticLabel: semanticLabel,
    props: WireBadgeProps(label: label, colorArgb: color?.toARGB32()),
    estimateSize: (_) =>
        label == null ? const Size.square(6) : Size(10 + label!.length * 8, 18),
    fallback: (_) => Text(label ?? '•'),
  );
}

/// Message shown within the page.
class NativeBanner extends NativeComponentWidget {
  /// Creates a banner.
  const NativeBanner({
    super.key,
    required this.message,
    this.title,
    this.icon,
    this.color,
    this.actionLabel,
    this.onAction,
    this.onClose,
    super.testId,
    super.policy,
  });

  /// Message.
  final String message;

  /// Title.
  final String? title;

  /// Leading icon.
  final NativeIconToken? icon;

  /// Accent color.
  final Color? color;

  /// Action text.
  final String? actionLabel;

  /// Called for the action.
  final VoidCallback? onAction;

  /// Shows a close button.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => NativeMessageSurface(
    kind: WireBannerKind.banner,
    message: message,
    title: title,
    icon: icon,
    color: color,
    actionLabel: actionLabel,
    onAction: onAction,
    onClose: onClose,
    testId: testId,
    policy: policy,
  );
}

/// Internal view behind banners, snackbars, and tooltips.
class NativeMessageSurface extends NativeComponentWidget {
  /// Creates the surface.
  const NativeMessageSurface({
    super.key,
    required this.kind,
    required this.message,
    this.title,
    this.icon,
    this.color,
    this.actionLabel,
    this.onAction,
    this.onClose,
    super.testId,
    super.policy,
  });

  /// Presentation.
  final WireBannerKind kind;

  /// Message.
  final String message;

  /// Title.
  final String? title;

  /// Leading icon.
  final NativeIconToken? icon;

  /// Accent color.
  final Color? color;

  /// Action text.
  final String? actionLabel;

  /// Called for the action.
  final VoidCallback? onAction;

  /// Called for the close button.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => host(
    componentId: NativeComponentIds.banner,
    props: WireBannerProps(
      kind: kind,
      title: title,
      message: message,
      icon: wireIcon(icon),
      tintArgb: color?.toARGB32(),
      actionLabel: onAction == null ? null : actionLabel,
      closable: onClose != null,
    ),
    onEvent: onAction == null && onClose == null
        ? null
        : (payload) {
            if (payload is! WireItemPressedEvent) return;
            (payload.index == -1 ? onClose : onAction)?.call();
          },
    fillWidth: kind != WireBannerKind.tooltip,
    estimateSize: (scale) => kind == WireBannerKind.tooltip
        ? Size((message.length * 7.5 + 24).clamp(40, 280), 36)
        : Size(320, (title == null ? 56 : 76) * scale),
    fallback: (_) => ColoredBox(
      color: const Color(0x1F8E8E93),
      child: Wrap(
        children: <Widget>[
          if (title != null) Text(title!),
          Text(message),
          if (onAction != null) fallbackTap(actionLabel ?? '', onTap: onAction),
          if (onClose != null) fallbackTap('Close', onTap: onClose),
        ],
      ),
    ),
  );
}

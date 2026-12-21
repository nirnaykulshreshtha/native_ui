import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../tokens/native_bar_items.dart';
import '../containers/native_surfaces.dart';
import '../native_platform_options.dart';

void _activate(List<NativeBarItem> items, WireEventPayload payload) {
  if (payload is! WireItemPressedEvent) return;
  final index = payload.index;
  if (index < 0 || index >= items.length || !items[index].enabled) return;
  items[index].onPressed?.call();
}

List<String> _labels(List<NativeBarItem> items) => <String>[
  for (final item in items) item.semanticLabel ?? item.label ?? item.icon!.name,
];

/// Floating group of actions: Liquid Glass buttons sharing one
/// `GlassEffectContainer` on iOS 26+, a Material 3 Expressive floating toolbar
/// on Android.
class NativeFloatingToolbar extends NativeComponentWidget {
  /// Creates a floating toolbar.
  const NativeFloatingToolbar({
    super.key,
    required this.items,
    this.direction = Axis.horizontal,
    this.ios,
    this.android = const NativeToolbarAndroidOptions(),
    this.spacing = 8,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Actions in reading order.
  final List<NativeBarItem> items;

  /// Layout direction.
  final Axis direction;

  /// Glass on iOS.
  final NativeToolbarIosOptions? ios;

  /// Colors on Android.
  final NativeToolbarAndroidOptions android;

  /// Gap between items. On iOS 26+, glass shapes closer than this blend.
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final length = items.length * 52.0 + 16;
    return host(
      componentId: NativeComponentIds.toolbar,
      props: WireToolbarProps(
        kind: WireToolbarKind.floating,
        items: items.map(wireBarItem).toList(),
        vertical: direction == Axis.vertical,
        vibrant: isAndroidTarget && android.vibrant,
        spacing: spacing,
        bottomInset: 0,
        glass: isIosTarget ? wireGlass(ios?.glass) : null,
      ),
      onEvent: (payload) => _activate(items, payload),
      estimateSize: (_) =>
          direction == Axis.vertical ? Size(64, length) : Size(length, 64),
      fallback: (_) => fallbackItems(
        labels: _labels(items),
        axis: direction,
        onTap: (i) => items[i].onPressed?.call(),
      ),
    );
  }
}

/// Docked bottom actions: `UIToolbar` on iOS, Material 3 `BottomAppBar` on
/// Android. Works as `Scaffold.bottomNavigationBar`.
class NativeBottomAppBar extends NativeComponentWidget {
  /// Creates a bottom app bar.
  const NativeBottomAppBar({
    super.key,
    required this.items,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Actions in reading order.
  final List<NativeBarItem> items;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    final height = defaultTargetPlatform == TargetPlatform.android ? 80 : 49;
    return host(
      componentId: NativeComponentIds.toolbar,
      props: WireToolbarProps(
        kind: WireToolbarKind.docked,
        items: items.map(wireBarItem).toList(),
        vertical: false,
        vibrant: false,
        spacing: 8,
        bottomInset: inset,
      ),
      onEvent: (payload) => _activate(items, payload),
      fillWidth: true,
      estimateSize: (_) => Size(360, height + inset),
      fallback: (_) => Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: fallbackItems(
          labels: _labels(items),
          onTap: (i) => items[i].onPressed?.call(),
        ),
      ),
    );
  }
}

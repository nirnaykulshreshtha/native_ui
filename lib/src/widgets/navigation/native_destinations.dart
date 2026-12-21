import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../tokens/native_bar_items.dart';
import '../native_platform_options.dart';

/// Shared single-selection behavior of bars, rails, and tabs.
abstract class _NativeDestinations extends NativeComponentWidget {
  const _NativeDestinations({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.backgroundColor,
    super.testId,
    super.policy,
    super.onDiagnostics,
  }) : assert(destinations.length >= 2, 'Provide at least two destinations.'),
       assert(
         selectedIndex >= 0 && selectedIndex < destinations.length,
         'selectedIndex is out of range.',
       );

  /// Destinations in reading order.
  final List<NativeNavigationDestination> destinations;

  /// Selected destination, owned by the app.
  final int selectedIndex;

  /// Called with the requested index. Also called when the selected
  /// destination is tapped again.
  final ValueChanged<int> onDestinationSelected;

  /// Background override.
  final Color? backgroundColor;

  Widget _build({
    required WireDestinationsKind kind,
    required Size estimate,
    double bottomInset = 0,
    bool scrollable = false,
    bool showLabels = true,
    bool fillWidth = true,
    bool fillHeight = false,
  }) {
    return host(
      componentId: NativeComponentIds.destinations,
      props: WireDestinationsProps(
        kind: kind,
        items: destinations.map(wireDestination).toList(),
        selectedIndex: selectedIndex,
        bottomInset: bottomInset,
        scrollable: scrollable,
        showLabels: showLabels,
        backgroundArgb: backgroundColor?.toARGB32(),
      ),
      onEvent: (payload) {
        if (payload is! WireItemPressedEvent) return;
        final index = payload.index;
        if (index < 0 || index >= destinations.length) return;
        if (destinations[index].enabled) onDestinationSelected(index);
      },
      controlled: true,
      fillWidth: fillWidth,
      fillHeight: fillHeight,
      estimateSize: (_) => estimate,
      fallback: (_) => Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: fallbackItems(
          labels: destinations.map((d) => d.label).toList(),
          selectedIndex: selectedIndex,
          onTap: onDestinationSelected,
          axis: kind == WireDestinationsKind.rail
              ? Axis.vertical
              : Axis.horizontal,
        ),
      ),
    );
  }
}

/// Native bottom navigation: `UITabBar` on iOS (floating Liquid Glass on
/// iOS 26+), Material 3 `NavigationBar` on Android.
///
/// Works as `Scaffold.bottomNavigationBar`. It covers the home indicator area
/// by itself.
class NativeNavigationBar extends _NativeDestinations {
  /// Creates a bottom navigation bar with two to five destinations.
  const NativeNavigationBar({
    super.key,
    required super.destinations,
    required super.selectedIndex,
    required super.onDestinationSelected,
    super.backgroundColor,
    this.android = const NativeNavigationBarAndroidOptions(),
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Label visibility on Android.
  final NativeNavigationBarAndroidOptions android;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    final height = defaultTargetPlatform == TargetPlatform.android ? 80 : 49;
    return _build(
      kind: WireDestinationsKind.bottomBar,
      estimate: Size(360, height + inset),
      bottomInset: inset,
      showLabels: !isAndroidTarget || android.showLabels,
    );
  }
}

/// Native tabs for switching views inside a screen: a segmented control on iOS,
/// Material 3 `PrimaryTabRow` on Android.
class NativeTabBar extends _NativeDestinations {
  /// Creates a tab bar.
  const NativeTabBar({
    super.key,
    required super.destinations,
    required super.selectedIndex,
    required super.onDestinationSelected,
    super.backgroundColor,
    this.android = const NativeTabBarAndroidOptions(),
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Scrolling on Android.
  final NativeTabBarAndroidOptions android;

  @override
  Widget build(BuildContext context) => _build(
    kind: WireDestinationsKind.tabs,
    estimate: const Size(360, 48),
    scrollable: isAndroidTarget && android.scrollable,
  );
}

/// Native side navigation for wide layouts: Material 3 `NavigationRail` on
/// Android. iOS has no rail, so it shows a vertical Liquid Glass button group.
///
/// Its parent must bound the height.
class NativeNavigationRail extends _NativeDestinations {
  /// Creates a navigation rail.
  const NativeNavigationRail({
    super.key,
    required super.destinations,
    required super.selectedIndex,
    required super.onDestinationSelected,
    super.backgroundColor,
    this.showLabels = true,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Whether destinations show labels.
  final bool showLabels;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 96,
    child: _build(
      kind: WireDestinationsKind.rail,
      estimate: Size(96, destinations.length * 72.0),
      showLabels: showLabels,
      fillHeight: true,
    ),
  );
}

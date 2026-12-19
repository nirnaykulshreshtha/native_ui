import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../bridge/messages.g.dart';
import '../bridge/wire_mapper.dart';
import '../fallback/fallback_policy.dart';
import '../tokens/native_bar_items.dart';
import '../tokens/native_tokens.dart';
import 'native_view_host.dart';

/// Base of the native components whose props can be built up front.
abstract class NativeComponentWidget extends StatelessWidget {
  /// Creates the shared configuration.
  const NativeComponentWidget({
    super.key,
    this.testId,
    this.policy = NativeRenderPolicy.nativePreferred,
    this.onDiagnostics,
  });

  /// UI test identifier (`accessibilityIdentifier` / `testTag`).
  final String? testId;

  /// Policy controlling native rendering vs non-mobile fallback.
  final NativeRenderPolicy policy;

  /// Optional structured diagnostics listener.
  final NativeDiagnosticsCallback? onDiagnostics;

  /// Hosts [props] natively.
  @protected
  Widget host({
    required String componentId,
    required WireComponentProps props,
    required Size Function(double fontScale) estimateSize,
    required WidgetBuilder fallback,
    ValueChanged<WireEventPayload>? onEvent,
    String? semanticLabel,
    bool fillWidth = false,
    bool fillHeight = false,
    bool stretchWidth = false,
    bool controlled = false,
    bool? passive,
    bool eager = false,
    Set<Factory<OneSequenceGestureRecognizer>> gestures =
        const <Factory<OneSequenceGestureRecognizer>>{},
  }) {
    return NativeViewHost(
      componentId: componentId,
      // Generated props compare deeply, so they are their own signature.
      propsSignature: <Object?>[props],
      buildProps: (_) => props,
      interactive: onEvent != null,
      onEvent: onEvent ?? (_) {},
      estimateSize: estimateSize,
      defaultFallbackBuilder: (context, _) => fallback(context),
      semanticLabel: semanticLabel,
      testId: testId,
      policy: policy,
      onDiagnostics: onDiagnostics,
      fillsAvailableWidth: fillWidth,
      fillsHeight: fillHeight,
      stretchesToTightWidth: stretchWidth,
      hasControlledValue: controlled,
      gestureRecognizers: eager ? _eager : gestures,
      hitTestBehavior: passive ?? onEvent == null
          ? PlatformViewHitTestBehavior.transparent
          : PlatformViewHitTestBehavior.opaque,
    );
  }
}

final Set<Factory<OneSequenceGestureRecognizer>> _eager =
    <Factory<OneSequenceGestureRecognizer>>{
      Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
    };

/// Lets a native control inside a vertical list win horizontal drags.
final Set<Factory<OneSequenceGestureRecognizer>> horizontalDragGestures =
    <Factory<OneSequenceGestureRecognizer>>{
      Factory<OneSequenceGestureRecognizer>(
        HorizontalDragGestureRecognizer.new,
      ),
    };

/// Maps an optional icon to its wire form.
WireIconToken? wireIcon(NativeIconToken? icon) =>
    icon == null ? null : WireMapper.mapIcon(icon);

/// Plain tappable label used where no native backend exists.
Widget fallbackTap(
  String label, {
  VoidCallback? onTap,
  bool? checked,
  bool button = true,
}) => Semantics(
  button: button,
  checked: checked,
  enabled: onTap != null,
  child: GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Text(checked == null ? label : '${checked ? '☑' : '☐'} $label'),
    ),
  ),
);

/// Maps a bar action to its wire form.
WireItem wireBarItem(NativeBarItem item) => WireItem(
  icon: item.icon == null ? null : WireMapper.mapIcon(item.icon!),
  label: item.label,
  semanticLabel: item.semanticLabel,
  badge: item.badge,
  enabled: item.enabled && item.onPressed != null,
  prominent: item.prominent,
  destructive: item.destructive,
  isSearch: false,
);

/// Maps a navigation destination to its wire form.
WireItem wireDestination(NativeNavigationDestination item) => WireItem(
  icon: item.icon == null ? null : WireMapper.mapIcon(item.icon!),
  selectedIcon: item.selectedIcon == null
      ? null
      : WireMapper.mapIcon(item.selectedIcon!),
  label: item.label,
  semanticLabel: item.semanticLabel,
  badge: item.badge,
  enabled: item.enabled,
  prominent: false,
  destructive: false,
  isSearch: item.isSearch,
);

/// Minimal row of labelled taps used where no native backend exists.
Widget fallbackItems({
  required List<String> labels,
  required ValueChanged<int> onTap,
  int? selectedIndex,
  Axis axis = Axis.horizontal,
}) {
  return Wrap(
    direction: axis,
    spacing: 16,
    runSpacing: 8,
    children: <Widget>[
      for (final (index, label) in labels.indexed)
        Semantics(
          button: true,
          selected: selectedIndex == null ? null : index == selectedIndex,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(index),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: index == selectedIndex ? FontWeight.w700 : null,
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

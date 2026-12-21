import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../tokens/native_tokens.dart';
import '../actions/native_actions.dart';
import '../native_platform_options.dart';

/// One button of a native dialog.
@immutable
class NativeDialogAction<T> {
  /// Creates a dialog button that completes the dialog with [value].
  const NativeDialogAction({
    required this.label,
    this.value,
    this.isCancel = false,
    this.destructive = false,
    this.enabled = true,
  });

  /// Button text.
  final String label;

  /// Result of the dialog when this button is chosen.
  final T? value;

  /// Whether this is the cancel button.
  final bool isCancel;

  /// Whether the action is destructive.
  final bool destructive;

  /// Whether the button can be chosen.
  final bool enabled;
}

/// Shows a system alert: `UIAlertController` on iOS, Material 3 `AlertDialog`
/// on Android. Completes with the chosen action's value, or null when
/// dismissed.
Future<T?> showNativeDialog<T>({
  required BuildContext context,
  required List<NativeDialogAction<T>> actions,
  String? title,
  String? message,
  NativeDialogAndroidOptions? android,
  bool dismissible = true,
}) => _show<T>(
  context,
  WireDialogKind.alert,
  actions,
  title: title,
  message: message,
  icon: isAndroidTarget ? android?.icon : null,
  dismissible: dismissible,
);

/// Shows choices from the bottom edge: an action sheet on iOS, a
/// `ModalBottomSheet` list on Android. Null when dismissed.
Future<T?> showNativeActionSheet<T>({
  required BuildContext context,
  required List<NativeDialogAction<T>> actions,
  String? title,
  String? message,
}) => _show<T>(
  context,
  WireDialogKind.actionSheet,
  actions,
  title: title,
  message: message,
);

Future<T?> _show<T>(
  BuildContext context,
  WireDialogKind kind,
  List<NativeDialogAction<T>> actions, {
  String? title,
  String? message,
  NativeIconToken? icon,
  bool dismissible = true,
}) {
  assert(actions.isNotEmpty, 'A dialog needs at least one action.');
  return Navigator.of(context, rootNavigator: true).push<T>(
    _NativePresentationRoute<T>(
      dismissible: dismissible,
      props: WireDialogProps(
        kind: kind,
        title: title,
        message: message,
        icon: wireIcon(icon),
        dismissible: dismissible,
        actions: <WireMenuItem>[
          for (final action in actions)
            wireMenuItem(
              NativeMenuItem(
                title: action.label,
                destructive: action.destructive,
                enabled: action.enabled,
              ),
              isCancel: action.isCancel,
            ),
        ],
      ),
      valueAt: (index) => actions[index].value,
    ),
  );
}

/// Invisible route that keeps the presenting native view alive. The platform
/// draws and animates the dialog, its dimming included.
class _NativePresentationRoute<T> extends PopupRoute<T> {
  _NativePresentationRoute({
    required this.props,
    required this.valueAt,
    required this.dismissible,
    this.onSelected,
  });

  final WireDialogProps props;
  final T? Function(int index) valueAt;
  final ValueChanged<int>? onSelected;
  final bool dismissible;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => Duration.zero;

  void _onEvent(WireEventPayload payload) {
    if (payload is! WireItemPressedEvent || !isActive) return;
    final index = payload.index;
    final chosen = index >= 0 && index < props.actions.length;
    if (isCurrent) {
      navigator?.pop(chosen ? valueAt(index) : null);
    } else {
      navigator?.removeRoute(this, chosen ? valueAt(index) : null);
    }
    if (chosen) onSelected?.call(index);
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => PopScope(
    canPop: dismissible,
    child: _PresentationHost(props: props, onSelect: _onEvent),
  );
}

class _PresentationHost extends NativeComponentWidget {
  const _PresentationHost({required this.props, required this.onSelect});

  final WireDialogProps props;
  final ValueChanged<WireEventPayload> onSelect;

  @override
  Widget build(BuildContext context) => host(
    componentId: NativeComponentIds.dialog,
    props: props,
    onEvent: onSelect,
    passive: false,
    fillWidth: true,
    fillHeight: true,
    estimateSize: (_) => MediaQuery.sizeOf(context),
    fallback: (_) => _FallbackDialog(props: props, onSelect: onSelect),
  );
}

class _FallbackDialog extends StatelessWidget {
  const _FallbackDialog({required this.props, required this.onSelect});

  final WireDialogProps props;
  final ValueChanged<WireEventPayload> onSelect;

  @override
  Widget build(BuildContext context) => Center(
    child: ColoredBox(
      color: const Color(0xFFF2F2F7),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle(
          style: const TextStyle(color: Color(0xFF000000)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (props.title != null) Text(props.title!),
              if (props.message != null) Text(props.message!),
              for (final (i, action) in props.actions.indexed)
                fallbackTap(
                  action.title,
                  onTap: action.enabled
                      ? () => onSelect(WireItemPressedEvent(index: i))
                      : null,
                ),
              if (props.dismissible)
                fallbackTap(
                  '✕',
                  onTap: () => onSelect(WireItemPressedEvent(index: -1)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Opens a native menu when its [child] is pressed for a moment.
class NativeContextMenu extends StatelessWidget {
  /// Creates a context menu region.
  const NativeContextMenu({
    super.key,
    required this.items,
    required this.child,
  });

  /// Menu entries.
  final List<NativeMenuItem> items;

  /// Content that reacts to the long press.
  final Widget child;

  void _open(BuildContext context, Offset position) {
    HapticFeedback.mediumImpact();
    Navigator.of(context, rootNavigator: true).push<void>(
      _NativePresentationRoute<void>(
        dismissible: true,
        valueAt: (_) {},
        onSelected: (index) {
          if (items[index].enabled) items[index].onSelected?.call();
        },
        props: WireDialogProps(
          kind: WireDialogKind.menu,
          actions: items.map(wireMenuItem).toList(),
          dismissible: true,
          anchorX: position.dx,
          anchorY: position.dy,
        ),
      ),
    );
  }

  void _openAtCenter(BuildContext context) {
    final box = context.findRenderObject()! as RenderBox;
    _open(context, box.localToGlobal(box.size.center(Offset.zero)));
  }

  @override
  Widget build(BuildContext context) => Semantics(
    onLongPress: () => _openAtCenter(context),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onLongPressStart: (details) => _open(context, details.globalPosition),
      onSecondaryTapUp: (details) => _open(context, details.globalPosition),
      child: child,
    ),
  );
}

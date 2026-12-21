import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../platform/bottom_bar_scope.dart';
import '../../tokens/native_tokens.dart';
import '../indicators/native_indicators.dart';
import 'native_sheets.dart';

/// Handle to a visible snackbar.
class NativeSnackbarController {
  NativeSnackbarController._(this._close);

  final VoidCallback _close;

  /// Dismisses the snackbar; does nothing once it is gone.
  void dismiss() => _close();
}

final Expando<NativeSnackbarController> _visible =
    Expando<NativeSnackbarController>('native_ui_kit snackbar');

/// Shows a short message near the bottom edge, replacing the previous one.
///
/// It sits above the bottom bar of the `NativeScaffold` around [context].
///
/// A snackbar with an action stays until it is used or dismissed when a screen
/// reader is on.
NativeSnackbarController showNativeSnackbar({
  required BuildContext context,
  required String message,
  NativeIconToken? icon,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 4),
  double bottomMargin = 16,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _visible[overlay]?.dismiss();
  final bars = BottomBarScope.read(context);

  final key = GlobalKey<_MessageState>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) {
      final media = MediaQuery.of(context);
      return Positioned(
        left: 16 + media.padding.left,
        right: 16 + media.padding.right,
        bottom:
            bottomMargin +
            (media.viewInsets.bottom > 0
                ? media.viewInsets.bottom
                : math.max(bars, media.padding.bottom)),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: _Message(
              key: key,
              offset: const Offset(0, 0.6),
              duration: media.accessibleNavigation && onAction != null
                  ? null
                  : duration,
              onGone: () {
                entry.remove();
                entry.dispose();
              },
              child: NativeMessageSurface(
                kind: WireBannerKind.snackbar,
                message: message,
                icon: icon,
                actionLabel: actionLabel,
                onAction: onAction == null
                    ? null
                    : () {
                        key.currentState?.close();
                        onAction();
                      },
              ),
            ),
          ),
        ),
      );
    },
  );
  overlay.insert(entry);
  SemanticsService.sendAnnouncement(
    View.of(context),
    message,
    Directionality.of(context),
  );
  return _visible[overlay] = NativeSnackbarController._(
    () => key.currentState?.close(),
  );
}

/// Fades its child in, waits, and fades it out again.
class _Message extends StatefulWidget {
  const _Message({
    super.key,
    required this.offset,
    required this.duration,
    required this.onGone,
    required this.child,
  });

  final Offset offset;
  final Duration? duration;
  final VoidCallback onGone;
  final Widget child;

  @override
  State<_Message> createState() => _MessageState();
}

class _MessageState extends State<_Message>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );
  Timer? _timer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    final duration = widget.duration;
    if (duration != null) _timer = Timer(duration, close);
  }

  /// Plays the exit animation and removes the message.
  void close() {
    if (_closing) return;
    _closing = true;
    _timer?.cancel();
    _controller.reverse().whenComplete(() {
      if (mounted) widget.onGone();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    final still = MediaQuery.disableAnimationsOf(context);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: still ? Offset.zero : widget.offset,
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// Shows a short native hint while its [child] is pressed for a moment.
class NativeTooltip extends StatefulWidget {
  /// Creates a tooltip.
  const NativeTooltip({super.key, required this.message, required this.child});

  /// Hint text; also the accessibility tooltip.
  final String message;

  /// Widget being explained.
  final Widget child;

  @override
  State<NativeTooltip> createState() => _NativeTooltipState();
}

class _NativeTooltipState extends State<NativeTooltip> {
  final _key = GlobalKey<_MessageState>();
  OverlayEntry? _entry;

  void _show() {
    if (_entry != null) return;
    final overlay = Overlay.of(context, rootOverlay: true);
    final box = context.findRenderObject()! as RenderBox;
    final anchor =
        box.localToGlobal(
          Offset.zero,
          ancestor: overlay.context.findRenderObject(),
        ) &
        box.size;
    _entry = OverlayEntry(
      builder: (context) => Positioned.fill(
        child: IgnorePointer(
          child: CustomSingleChildLayout(
            delegate: AnchoredLayout(
              anchor: anchor,
              safeArea: MediaQuery.paddingOf(context),
              preferBelow: false,
            ),
            child: _Message(
              key: _key,
              offset: Offset.zero,
              duration: const Duration(milliseconds: 1800),
              onGone: _remove,
              child: NativeMessageSurface(
                kind: WireBannerKind.tooltip,
                message: widget.message,
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_entry!);
  }

  void _remove() {
    _entry
      ?..remove()
      ..dispose();
    _entry = null;
  }

  @override
  void dispose() {
    _remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    tooltip: widget.message,
    child: GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onLongPress: _show,
      child: widget.child,
    ),
  );
}

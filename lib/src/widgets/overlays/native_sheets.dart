import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../theme/native_design_tokens.dart';
import '../containers/native_surfaces.dart';
import '../native_platform_options.dart';

bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

/// Material 3's emphasized decelerate and accelerate curves.
const Cubic _materialEnter = Cubic(0.05, 0.7, 0.1, 1);
const Cubic _materialExit = Cubic(0.3, 0, 0.8, 0.15);

/// Native sheet background behind Flutter content.
class _SheetSurface extends NativeComponentWidget {
  const _SheetSurface({required this.cornerRadius});

  final double cornerRadius;

  @override
  Widget build(BuildContext context) => host(
    componentId: NativeComponentIds.surface,
    props: WireSurfaceProps(
      style: WireSurfaceStyle.sheet,
      cornerRadius: cornerRadius,
    ),
    fillWidth: true,
    fillHeight: true,
    estimateSize: (_) => const Size(48, 48),
    fallback: (_) => const ColoredBox(color: Color(0xFFF2F2F7)),
  );
}

/// Shows Flutter content in a bottom sheet with a native surface.
///
/// Without [detents] the sheet is as tall as its content. With them it rests at
/// those fractions of the screen height, opening at the first. Dragging down or
/// tapping outside dismisses it when [dismissible] is true.
Future<T?> showNativeBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  List<double>? detents,
  bool dismissible = true,
  bool showDragHandle = true,
  double cornerRadius = 28,
  String barrierLabel = 'Dismiss',
}) {
  assert(
    detents == null ||
        detents.isNotEmpty && detents.every((d) => d > 0 && d <= 1),
    'Detents are fractions above 0 and up to 1.',
  );
  return Navigator.of(context, rootNavigator: true).push<T>(
    _SheetRoute<T>(
      builder: builder,
      detents: detents == null ? null : (<double>[...detents]..sort()),
      initialDetent: detents?.first,
      dismissible: dismissible,
      showDragHandle: showDragHandle,
      cornerRadius: cornerRadius,
      barrierLabel: barrierLabel,
    ),
  );
}

class _SheetRoute<T> extends PopupRoute<T> {
  _SheetRoute({
    required this.builder,
    required this.detents,
    required this.initialDetent,
    required this.dismissible,
    required this.showDragHandle,
    required this.cornerRadius,
    required this.barrierLabel,
  });

  final WidgetBuilder builder;
  final List<double>? detents;
  final double? initialDetent;
  final bool dismissible;
  final bool showDragHandle;
  final double cornerRadius;

  @override
  final String barrierLabel;

  @override
  Color get barrierColor => const Color(0x52000000);

  @override
  bool get barrierDismissible => dismissible;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 260);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => PopScope(
    canPop: dismissible,
    child: _Sheet(route: this),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(
            CurvedAnimation(
              parent: animation,
              curve: _isAndroid ? _materialEnter : Curves.easeOutCubic,
              reverseCurve: _isAndroid
                  ? _materialExit.flipped
                  : Curves.easeInCubic,
            ),
          ),
      child: child,
    );
  }
}

class _Sheet extends StatefulWidget {
  const _Sheet({required this.route});

  final _SheetRoute<dynamic> route;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  /// Distance the sheet is pulled down from its resting place.
  double _pulled = 0;
  late double? _detent = widget.route.initialDetent;
  bool _dragging = false;

  void _update(DragUpdateDetails details, double screenHeight) {
    final delta = details.primaryDelta ?? 0;
    setState(() {
      _dragging = true;
      final detents = widget.route.detents;
      if (detents != null && _pulled <= 0) {
        final next = _detent! - delta / screenHeight;
        if (next >= detents.first) {
          _detent = math.min(next, detents.last);
          return;
        }
      }
      _pulled = math.max(0, _pulled + delta);
    });
  }

  void _end(double velocity, double sheetHeight) {
    final route = widget.route;
    final dismiss =
        route.dismissible &&
        _pulled > 0 &&
        (velocity > 700 || _pulled > sheetHeight * 0.35);
    if (dismiss) {
      setState(() => _dragging = false);
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _dragging = false;
      _pulled = 0;
      final detents = route.detents;
      if (detents == null) return;
      // A flick chooses the next stop in its direction.
      final target = _detent! - velocity * 0.0002;
      _detent = detents.reduce(
        (a, b) => (a - target).abs() <= (b - target).abs() ? a : b,
      );
    });
  }

  /// Hands a downward drag to the sheet once a list inside is at its top.
  bool _onScroll(ScrollNotification notification, double available) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is OverscrollNotification && notification.overscroll < 0) {
      final drag = notification.dragDetails;
      if (drag != null) {
        final delta = -notification.overscroll;
        _update(
          DragUpdateDetails(
            globalPosition: drag.globalPosition,
            delta: Offset(0, delta),
            primaryDelta: delta,
          ),
          available,
        );
      }
    } else if (notification is ScrollEndNotification && _dragging) {
      _end(
        notification.dragDetails?.primaryVelocity ?? 0,
        context.size?.height ?? 400,
      );
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final route = widget.route;
    final available = media.size.height - media.padding.top - 8;
    final keyboard = media.viewInsets.bottom;
    final height = _detent == null ? null : available * _detent!;
    final duration = _dragging || media.disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 260);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (route.showDragHandle) const _DragHandle(),
        Flexible(
          fit: height == null ? FlexFit.loose : FlexFit.tight,
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            removeBottom: keyboard > 0,
            // Lists stop at their ends, so that pulling further moves the
            // sheet, as both platforms' sheets do.
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                physics: const ClampingScrollPhysics(),
                overscroll: false,
              ),
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) => _onScroll(n, available),
                child: Builder(builder: route.builder),
              ),
            ),
          ),
        ),
      ],
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedPadding(
        duration: duration,
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.only(bottom: keyboard),
        child: AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _pulled, 0),
          height: height == null
              ? null
              : math.min(height, available - keyboard),
          constraints: BoxConstraints(
            maxWidth: 640,
            maxHeight: math.max(120, available - keyboard),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onVerticalDragUpdate: (d) => _update(d, available),
            onVerticalDragEnd: (d) =>
                _end(d.primaryVelocity ?? 0, context.size?.height ?? 400),
            onVerticalDragCancel: () {
              if (_dragging) _end(0, double.infinity);
            },
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: _SheetSurface(cornerRadius: route.cornerRadius),
                ),
                content,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The platform's sheet handle: `BottomSheetDefaults.DragHandle` sizes on
/// Android, the grabber on iOS.
class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    final android = _isAndroid;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: android ? 22 : 10),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: android
                ? NativeColors.of(context).secondaryLabel
                : const Color(0x668E8E93),
            borderRadius: const BorderRadius.all(Radius.circular(3)),
          ),
          child: SizedBox(width: android ? 32 : 36, height: android ? 4 : 5),
        ),
      ),
    );
  }
}

/// Shows Flutter content in a glass or tonal surface next to the widget that
/// owns [context].
Future<T?> showNativePopover<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double width = 280,
  EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  NativePopoverIosOptions? ios,
  String barrierLabel = 'Dismiss',
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final box = context.findRenderObject()! as RenderBox;
  final origin = box.localToGlobal(
    Offset.zero,
    ancestor: navigator.context.findRenderObject(),
  );
  return navigator.push<T>(
    _PopoverRoute<T>(
      anchor: origin & box.size,
      barrierLabel: barrierLabel,
      child: SizedBox(
        width: width,
        // Android has no glass, so its popover is a raised Material card.
        child: isIosTarget
            ? NativeGlassContainer(
                padding: padding,
                glass: ios?.glass,
                child: Builder(builder: builder),
              )
            : NativeCard(
                style: NativeCardStyle.elevated,
                padding: padding,
                child: Builder(builder: builder),
              ),
      ),
    ),
  );
}

class _PopoverRoute<T> extends PopupRoute<T> {
  _PopoverRoute({
    required this.anchor,
    required this.child,
    required this.barrierLabel,
  });

  final Rect anchor;
  final Widget child;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => CustomSingleChildLayout(
    delegate: AnchoredLayout(
      anchor: anchor,
      safeArea: MediaQuery.paddingOf(context),
      preferBelow: true,
    ),
    child: child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      // Material surfaces do not overshoot.
      curve: _isAndroid ? _materialEnter : Curves.easeOutBack,
    );
    final size = MediaQuery.sizeOf(context);
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        alignment: Alignment(
          anchor.center.dx / size.width * 2 - 1,
          anchor.center.dy / size.height * 2 - 1,
        ),
        scale: Tween<double>(begin: 0.8, end: 1).animate(curved),
        child: child,
      ),
    );
  }
}

/// Places a child beside an anchor and inside the safe area.
class AnchoredLayout extends SingleChildLayoutDelegate {
  /// Creates the delegate.
  const AnchoredLayout({
    required this.anchor,
    required this.safeArea,
    required this.preferBelow,
  });

  /// Widget the child belongs to.
  final Rect anchor;

  /// Insets to stay clear of.
  final EdgeInsets safeArea;

  /// Whether the child goes below the anchor when both sides fit.
  final bool preferBelow;

  static const double _margin = 8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(safeArea + const EdgeInsets.all(_margin));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final left = safeArea.left + _margin;
    final right = size.width - safeArea.right - _margin - childSize.width;
    final top = safeArea.top + _margin;
    final bottom = size.height - safeArea.bottom - _margin - childSize.height;
    final below = anchor.bottom + _margin;
    final above = anchor.top - _margin - childSize.height;
    final y = preferBelow
        ? (below <= bottom ? below : above)
        : (above >= top ? above : below);
    return Offset(
      (anchor.center.dx - childSize.width / 2).clamp(
        left,
        math.max(left, right),
      ),
      y.clamp(top, math.max(top, bottom)),
    );
  }

  @override
  bool shouldRelayout(AnchoredLayout oldDelegate) =>
      anchor != oldDelegate.anchor || safeArea != oldDelegate.safeArea;
}

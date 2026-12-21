import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Page route with the platform's own transition and back gesture.
///
/// iOS slides pages horizontally and supports swiping back from the leading
/// edge. Android slides and fades, and follows the system predictive back
/// gesture. With animations turned off in the system, pages switch at once.
class NativePageRoute<T> extends PageRoute<T> {
  /// Creates a route showing [builder].
  NativePageRoute({
    required this.builder,
    super.settings,
    super.fullscreenDialog,
    this.maintainState = true,
  });

  /// Builds the page.
  final WidgetBuilder builder;

  @override
  final bool maintainState;

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration =>
      Duration(milliseconds: _isAndroid ? 350 : 420);

  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: _isAndroid ? 300 : 420);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: builder(context),
  );

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) =>
      nextRoute is NativePageRoute && !nextRoute.fullscreenDialog;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return _isAndroid
        ? _AndroidTransition(
            route: this,
            animation: animation,
            secondaryAnimation: secondaryAnimation,
            child: child,
          )
        : _IosTransition(
            route: this,
            animation: animation,
            secondaryAnimation: secondaryAnimation,
            child: child,
          );
  }

  AnimationController get _controller => controller!;

  void _finishSwipe({required bool pop, required double velocity}) {
    final navigator = this.navigator;
    if (pop && isCurrent) {
      navigator?.pop();
      // pop() starts the normal reverse animation; continue at finger speed.
      if (_controller.isAnimating || _controller.value > 0) {
        _controller.animateBack(
          0,
          duration: Duration(
            milliseconds: (320 * _controller.value).round().clamp(80, 320),
          ),
          curve: Curves.easeOutCubic,
        );
      }
    } else {
      _controller.animateTo(
        1,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
    if (_controller.isAnimating) {
      late AnimationStatusListener listener;
      listener = (_) {
        navigator?.didStopUserGesture();
        _controller.removeStatusListener(listener);
      };
      _controller.addStatusListener(listener);
    } else {
      navigator?.didStopUserGesture();
    }
  }
}

/// Close to the spring UIKit uses for pushes.
const Cubic _iosCurve = Cubic(0.2, 0.9, 0.3, 1);

class _IosTransition extends StatelessWidget {
  const _IosTransition({
    required this.route,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final NativePageRoute<dynamic> route;
  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    // While a finger drives the page, it must track the finger exactly.
    final linear = route.popGestureInProgress;
    Animation<double> curved(Animation<double> parent) => linear
        ? parent
        : CurvedAnimation(
            parent: parent,
            curve: _iosCurve,
            reverseCurve: _iosCurve.flipped,
          );
    final primary = curved(animation);
    final secondary = curved(secondaryAnimation);
    final enter = route.fullscreenDialog
        ? const Offset(0, 1)
        : const Offset(1, 0);

    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.3, 0),
      ).animate(secondary),
      textDirection: direction,
      transformHitTests: false,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: enter,
          end: Offset.zero,
        ).animate(primary),
        textDirection: direction,
        child: Stack(
          fit: StackFit.passthrough,
          children: <Widget>[
            child,
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: 24 + MediaQuery.paddingOf(context).left,
              child: _EdgeSwipe(route: route),
            ),
          ],
        ),
      ),
    );
  }
}

class _EdgeSwipe extends StatefulWidget {
  const _EdgeSwipe({required this.route});

  final NativePageRoute<dynamic> route;

  @override
  State<_EdgeSwipe> createState() => _EdgeSwipeState();
}

class _EdgeSwipeState extends State<_EdgeSwipe> {
  late final HorizontalDragGestureRecognizer _recognizer =
      HorizontalDragGestureRecognizer(debugOwner: this)
        ..onStart = _start
        ..onUpdate = _update
        ..onEnd = ((details) => _end(details.primaryVelocity ?? 0))
        ..onCancel = (() => _end(0));
  bool _dragging = false;

  double get _sign => Directionality.of(context) == TextDirection.rtl ? -1 : 1;

  @override
  void dispose() {
    _recognizer.dispose();
    super.dispose();
  }

  void _start(DragStartDetails details) {
    _dragging = true;
    widget.route.navigator?.didStartUserGesture();
  }

  void _update(DragUpdateDetails details) {
    if (!_dragging) return;
    final width = MediaQuery.sizeOf(context).width;
    widget.route._controller.value -=
        (details.primaryDelta ?? 0) * _sign / width;
  }

  void _end(double velocity) {
    if (!_dragging) return;
    _dragging = false;
    final directed = velocity * _sign;
    final pop = directed.abs() > 300
        ? directed > 0
        : widget.route._controller.value < 0.5;
    widget.route._finishSwipe(pop: pop, velocity: directed);
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (event) {
      if (widget.route.popGestureEnabled) _recognizer.addPointer(event);
    },
  );
}

/// Material 3's emphasized decelerate curve.
const Cubic _androidCurve = Cubic(0.05, 0.7, 0.1, 1);

class _AndroidTransition extends StatefulWidget {
  const _AndroidTransition({
    required this.route,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
  });

  final NativePageRoute<dynamic> route;
  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  @override
  State<_AndroidTransition> createState() => _AndroidTransitionState();
}

class _AndroidTransitionState extends State<_AndroidTransition>
    with WidgetsBindingObserver {
  bool _gesture = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Whether this page is the one on screen: not in a hidden tab, and with
  /// nothing above any navigator around it.
  bool get _onScreen {
    if (!TickerMode.valuesOf(context).enabled) return false;
    var navigator = widget.route.navigator;
    while (navigator != null) {
      final outer = ModalRoute.of(navigator.context);
      if (outer == null) return true;
      if (!outer.isCurrent) return false;
      navigator = outer.navigator;
    }
    return true;
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (backEvent.isButtonEvent ||
        !_onScreen ||
        !widget.route.isCurrent ||
        !widget.route.popGestureEnabled) {
      return false;
    }
    widget.route.handleStartBackGesture(progress: 1 - backEvent.progress);
    setState(() => _gesture = true);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) => widget
      .route
      .handleUpdateBackGestureProgress(progress: 1 - backEvent.progress);

  @override
  void handleCancelBackGesture() {
    widget.route.handleCancelBackGesture();
    setState(() => _gesture = false);
  }

  @override
  void handleCommitBackGesture() => widget.route.handleCommitBackGesture();

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    // Decelerates in both directions: most of the move happens at once.
    final primary = _gesture
        ? widget.animation
        : CurvedAnimation(
            parent: widget.animation,
            curve: _androidCurve,
            reverseCurve: _androidCurve.flipped,
          );
    final secondary = CurvedAnimation(
      parent: widget.secondaryAnimation,
      curve: _androidCurve,
      reverseCurve: _androidCurve.flipped,
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.25, 0),
      ).animate(secondary),
      textDirection: direction,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: widget.route.fullscreenDialog
              ? const Offset(0, 0.2)
              : const Offset(0.25, 0),
          end: Offset.zero,
        ).animate(primary),
        textDirection: direction,
        child: FadeTransition(
          // A leaving page fades out at the start, so that two pages are
          // not readable on top of each other for long.
          opacity: CurvedAnimation(
            parent: widget.animation,
            curve: const Interval(0, 0.35),
            reverseCurve: const Interval(0.65, 1),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

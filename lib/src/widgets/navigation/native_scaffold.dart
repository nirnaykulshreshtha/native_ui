import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../platform/bottom_bar_scope.dart';
import '../../platform/scroll_under_scope.dart';
import '../../theme/native_theme.dart';
import 'native_navigation.dart';

/// Screen layout: a Flutter [body] with native bars.
///
/// The body shrinks above the keyboard, and bars handle the status bar and home
/// indicator themselves. Routing stays with Flutter's `Navigator`. The bars also
/// work in Flutter's own `Scaffold`.
class NativeScaffold extends StatefulWidget {
  /// Creates a screen layout.
  const NativeScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.bottomBar,
    this.navigationRail,
    this.floatingToolbar,
    this.floatingActionButton,
    this.backgroundColor,
    this.extendBodyBehindBottomBar,
    this.extendBodyBehindAppBar = false,
    this.hideToolbarOnScroll = true,
  });

  /// Top bar.
  ///
  /// On iOS a medium or large title shrinks along with the scrolling [body].
  /// The body then starts below the collapsed bar and receives the rest of the
  /// title's height as top `MediaQuery` padding. Lists without explicit padding
  /// apply it by themselves; others add `MediaQuery.paddingOf(context).top`.
  final NativeAppBar? appBar;

  /// Any Flutter content.
  final Widget body;

  /// Usually a [NativeNavigationBar] or [NativeBottomAppBar].
  final Widget? bottomBar;

  /// Side navigation for wide layouts.
  final NativeNavigationRail? navigationRail;

  /// Toolbar floating above the bottom edge.
  final NativeFloatingToolbar? floatingToolbar;

  /// Button above the bottom edge on the trailing side.
  final Widget? floatingActionButton;

  /// Screen background.
  final Color? backgroundColor;

  /// Whether [body] continues behind [bottomBar]. Defaults to true on iOS, so
  /// the floating glass bar has content to refract. The body then receives the
  /// bar height as bottom `MediaQuery` padding.
  final bool? extendBodyBehindBottomBar;

  /// Whether [body] continues behind [appBar], so it blurs under the bar while
  /// scrolling. The body then receives the bar height as top `MediaQuery`
  /// padding, which lists without explicit padding apply by themselves.
  final bool extendBodyBehindAppBar;

  /// Whether [floatingToolbar] slides away while scrolling down.
  final bool hideToolbarOnScroll;

  @override
  State<NativeScaffold> createState() => _NativeScaffoldState();
}

class _NativeScaffoldState extends State<NativeScaffold>
    with WidgetsBindingObserver {
  double _bottomBarHeight = 0;
  bool _scrolled = false;
  bool _toolbarHidden = false;
  bool _draggedByUser = false;
  final ValueNotifier<double> _offset = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// iOS scrolls to the top when the status bar is tapped.
  @override
  void handleStatusBarTap() {
    if (!TickerMode.valuesOf(context).enabled) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final controller = PrimaryScrollController.maybeOf(context);
    if (controller == null || !controller.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpTo(0);
    } else {
      unawaited(
        controller.animateTo(
          0,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _offset.dispose();
    super.dispose();
  }

  double get _collapsible => widget.appBar?.collapsibleHeight ?? 0;

  /// Follows position changes that are not scrolls, like a restored list.
  bool _onMetrics(ScrollMetricsNotification notification) {
    if (notification.depth == 0 &&
        notification.metrics.axis == Axis.vertical &&
        mounted) {
      _track(notification.metrics);
    }
    return false;
  }

  void _track(ScrollMetrics metrics) {
    if (_collapsible == 0) return;
    _offset.value = metrics.pixels - metrics.minScrollExtent;
    final scrolled = _offset.value >= _collapsible - 0.5;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
  }

  /// Never leaves a tall title half cut off.
  void _settleTitle(BuildContext scrollContext) {
    if (_offset.value <= 0 || _offset.value >= _collapsible) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scrollContext.mounted) return;
      final position = Scrollable.maybeOf(scrollContext)?.position;
      if (position == null || position.isScrollingNotifier.value) return;
      final start = position.minScrollExtent;
      final offset = position.pixels - start;
      if (offset <= 0 || offset >= _collapsible) return;
      final target = offset < _collapsible / 2 ? start : start + _collapsible;
      if (target > position.maxScrollExtent) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        position.jumpTo(target);
      } else {
        unawaited(
          position.animateTo(
            target,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
          ),
        );
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final metrics = notification.metrics;
    final offset = metrics.pixels - metrics.minScrollExtent;
    // Collapsing gives the body more room. Pages that barely scroll keep the
    // tall bar, or it would jump back and forth.
    final scrolled = _collapsible > 0
        ? offset >= _collapsible - 0.5
        : _scrolled
        ? offset > 4
        : offset > 16 && metrics.maxScrollExtent > 96;
    _offset.value = offset;
    if (notification is ScrollStartNotification &&
        notification.dragDetails != null) {
      _draggedByUser = true;
    } else if (notification is ScrollEndNotification && _draggedByUser) {
      _draggedByUser = false;
      final scrollContext = notification.context;
      if (scrollContext != null) _settleTitle(scrollContext);
    }
    var hidden = _toolbarHidden;
    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0;
      if (delta > 2 && offset > 16) hidden = true;
      if (delta < -2 || offset <= 0) hidden = false;
    }
    if (scrolled != _scrolled || hidden != _toolbarHidden) {
      setState(() {
        _scrolled = scrolled;
        _toolbarHidden = hidden;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final hasBottomBar = widget.bottomBar != null;
    final extend =
        widget.extendBodyBehindBottomBar ??
        defaultTargetPlatform == TargetPlatform.iOS;
    final barHeight = hasBottomBar ? _bottomBarHeight : 0.0;
    final keyboard = media.viewInsets.bottom;
    final bodyBottom = math.max(extend ? 0.0 : barHeight, keyboard);
    // What still covers the body's bottom edge after it was laid out.
    final coveredBottom = keyboard > 0
        ? 0.0
        : hasBottomBar
        ? (extend ? barHeight : 0.0)
        : media.padding.bottom;
    final appBar = widget.appBar;
    final behindAppBar = appBar != null && widget.extendBodyBehindAppBar;
    final collapsible = _collapsible;

    final body = MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(
          top: appBar == null
              ? null
              : behindAppBar
              ? media.padding.top + appBar.preferredSize.height
              : collapsible,
          bottom: coveredBottom,
        ),
        viewInsets: media.viewInsets.copyWith(bottom: 0),
      ),
      child: widget.navigationRail == null
          ? widget.body
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SafeArea(right: false, child: widget.navigationRail!),
                Expanded(child: widget.body),
              ],
            ),
    );

    final area = Stack(
      children: <Widget>[
        Positioned.fill(
          bottom: bodyBottom,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: _onMetrics,
              child: hasBottomBar
                  ? BottomBarScope(
                      // A body that stops above an outer bar puts this bar on top
                      // of it.
                      height:
                          barHeight +
                          (extend ? 0 : BottomBarScope.read(context)),
                      child: body,
                    )
                  : body,
            ),
          ),
        ),
        if (hasBottomBar)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _HeightReporter(
              onChanged: (height) {
                if (mounted && height != _bottomBarHeight) {
                  setState(() => _bottomBarHeight = height);
                }
              },
              child: widget.bottomBar!,
            ),
          ),
        if (widget.floatingToolbar != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: bodyBottom + coveredBottom + 16,
            child: AnimatedSlide(
              offset: Offset(
                0,
                widget.hideToolbarOnScroll && _toolbarHidden ? 3 : 0,
              ),
              duration: media.disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 300),
              curve: Curves.easeInOutCubicEmphasized,
              child: Center(heightFactor: 1, child: widget.floatingToolbar),
            ),
          ),
        if (widget.floatingActionButton != null)
          PositionedDirectional(
            end: 16 + media.padding.right,
            bottom:
                bodyBottom +
                coveredBottom +
                (widget.floatingToolbar == null ? 16 : 96),
            child: widget.floatingActionButton!,
          ),
      ],
    );
    final bar = appBar == null
        ? null
        : ScrollUnderScope(
            scrolled: _scrolled,
            offset: collapsible > 0 ? _offset : null,
            child: appBar,
          );
    final Widget content = behindAppBar || collapsible > 0
        ? Stack(
            children: <Widget>[
              Positioned.fill(
                top: behindAppBar
                    ? 0
                    : media.padding.top + NativeAppBar.collapsedHeight,
                child: area,
              ),
              Positioned(left: 0, right: 0, top: 0, child: bar!),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ?bar,
              Expanded(child: area),
            ],
          );
    // Keeps the clock and the gesture bar readable over the bars.
    final dark =
        (NativeTheme.of(context).brightness ?? media.platformBrightness) ==
        Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: const Color(0x00000000),
            systemNavigationBarColor: const Color(0x00000000),
            systemNavigationBarContrastEnforced: false,
            systemNavigationBarIconBrightness: dark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: widget.backgroundColor == null
          ? content
          : ColoredBox(color: widget.backgroundColor!, child: content),
    );
  }
}

class _HeightReporter extends SingleChildRenderObjectWidget {
  const _HeightReporter({required this.onChanged, required super.child});

  final ValueChanged<double> onChanged;

  @override
  _RenderHeightReporter createRenderObject(BuildContext context) =>
      _RenderHeightReporter(onChanged);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHeightReporter renderObject,
  ) => renderObject.onChanged = onChanged;
}

class _RenderHeightReporter extends RenderProxyBox {
  _RenderHeightReporter(this.onChanged);

  ValueChanged<double> onChanged;
  double? _reported;

  @override
  void performLayout() {
    super.performLayout();
    if (_reported == size.height) return;
    final height = _reported = size.height;
    WidgetsBinding.instance.addPostFrameCallback((_) => onChanged(height));
  }
}

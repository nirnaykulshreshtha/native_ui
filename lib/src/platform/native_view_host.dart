import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../bridge/messages.g.dart';
import '../bridge/native_bridge.dart';
import '../bridge/protocol_constants.dart';
import '../bridge/wire_mapper.dart';
import '../catalog/capabilities.dart';
import '../fallback/fallback_policy.dart';
import '../theme/native_theme.dart';
import 'measured_size_cache.dart';

/// Optional [InheritedWidget] allowing tests to inject a [NativePlatformBridge]
/// across an entire widget subtree without passing `bridge` on every widget.
class NativeBridgeScope extends InheritedWidget {
  /// Provides [bridge] to descendant `native_ui_kit` widgets.
  const NativeBridgeScope({
    super.key,
    required this.bridge,
    required super.child,
  });

  /// Injected platform bridge used by descendant widgets.
  final NativePlatformBridge bridge;

  /// Returns the nearest [NativePlatformBridge] from [context], or `null`.
  static NativePlatformBridge? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<NativeBridgeScope>()
        ?.bridge;
  }

  @override
  bool updateShouldNotify(covariant NativeBridgeScope oldWidget) {
    return !identical(bridge, oldWidget.bridge);
  }
}

/// Platform minimum touch target: 44pt on iOS, 48dp on Android.
double get nativeMinTouchTarget =>
    defaultTargetPlatform == TargetPlatform.android ? 48.0 : 44.0;

enum _HostMode { resolving, nativeActive, fallbackActive, errorActive }

/// Values resolved by [NativeViewHost] that a component needs when building its
/// own wire props.
@immutable
class NativePropsContext {
  const NativePropsContext({
    required this.textDirection,
    required this.stretchWidth,
  });

  /// Ambient text direction, for resolving directional insets.
  final TextDirection textDirection;

  /// Whether the parent dictates an exact width the native control should fill.
  final bool stretchWidth;
}

/// Shared internal platform-view host behind every native component widget.
///
/// Owns everything that is not component specific: capability lookup, revision
/// and event ordering, intrinsic measurement, constraint reporting, fallback
/// and error policy, and disposal. A component supplies only its typed props,
/// its size estimate, its fallback, and its event handler.
class NativeViewHost extends StatefulWidget {
  const NativeViewHost({
    super.key,
    required this.componentId,
    required this.propsSignature,
    required this.buildProps,
    required this.onEvent,
    required this.estimateSize,
    required this.defaultFallbackBuilder,
    this.interactive = true,
    this.fillsAvailableWidth = false,
    this.stretchesToTightWidth = false,
    this.fillsHeight = false,
    this.hasControlledValue = false,
    this.hitTestBehavior = PlatformViewHitTestBehavior.opaque,
    this.semanticLabel,
    this.semanticHint,
    this.testId,
    this.androidCompositionMode = AndroidCompositionMode.surfaceHybrid,
    this.policy = NativeRenderPolicy.nativePreferred,
    this.fallbackBuilder,
    this.onDiagnostics,
    this.gestureRecognizers = const <Factory<OneSequenceGestureRecognizer>>{},
    this.bridge,
  });

  /// Component identifier from [NativeComponentIds].
  final String componentId;

  /// Every value [buildProps] reads, compared by equality to skip redundant
  /// native updates.
  final List<Object?> propsSignature;

  /// Builds the component's typed wire props.
  final WireComponentProps Function(NativePropsContext context) buildProps;

  /// Handles a native event that passed generation, sequence, and action
  /// checks. Never called while [interactive] is false.
  final ValueChanged<WireEventPayload> onEvent;

  /// Estimates the size used until native reports a measurement.
  final Size Function(double fontScale) estimateSize;

  /// Builds the fallback used when [fallbackBuilder] is not supplied.
  final Widget Function(BuildContext context, Size estimatedSize)
  defaultFallbackBuilder;

  /// Whether the control currently accepts user interaction.
  final bool interactive;

  /// Whether the control expands to the maximum width its parent allows.
  final bool fillsAvailableWidth;

  /// Whether the control stretches when its parent dictates an exact width.
  final bool stretchesToTightWidth;

  /// Whether the control fills the height its parent dictates.
  final bool fillsHeight;

  /// Whether Dart owns a value that native changes optimistically (selection,
  /// toggles). After each event the current Dart value is sent again, so native
  /// reverts when the app declines the change.
  final bool hasControlledValue;

  /// How the platform view takes part in Flutter hit testing.
  final PlatformViewHitTestBehavior hitTestBehavior;

  final String? semanticLabel;
  final String? semanticHint;
  final String? testId;
  final AndroidCompositionMode androidCompositionMode;
  final NativeRenderPolicy policy;
  final NativeFallbackBuilder? fallbackBuilder;
  final NativeDiagnosticsCallback? onDiagnostics;
  final Set<Factory<OneSequenceGestureRecognizer>> gestureRecognizers;
  final NativePlatformBridge? bridge;

  @override
  State<NativeViewHost> createState() => _NativeViewHostState();
}

class _NativeViewHostState extends State<NativeViewHost>
    with AutomaticKeepAliveClientMixin<NativeViewHost>
    implements NativeViewClient {
  static int _nextViewCounter = 0;

  /// Views that stay alive in a list after scrolling away, oldest first.
  ///
  /// iOS shows a new platform view a few frames after Flutter lays it out, so
  /// recreating one on every pass makes it blink. The limit bounds the memory.
  /// Android is left alone: views kept alive there make scrolling stutter.
  static final Set<_NativeViewHostState> _retained = <_NativeViewHostState>{};
  static const int _maxRetained = 32;

  late final String _viewId;
  late NativePlatformBridge _bridge;

  int _generation = 1;
  int _revision = 0;
  int _lastEventSequence = 0;
  int _ackedEventSequence = 0;
  int _lastMeasuredRevision = 0;
  String _activeActionId = '';
  bool _disposed = false;

  _HostMode _mode = _HostMode.resolving;
  NativeCapabilities? _capabilities;
  NativeFallbackContext? _fallbackContext;
  NativeDiagnostic? _lastError;

  Size? _measuredSize;
  double? _maxConstraintWidth;
  double? _maxConstraintHeight;
  bool _hasTightWidth = false;
  List<Object?>? _lastSyncedSignature;
  bool _syncInFlight = false;
  bool _pendingResync = false;

  @override
  int get generation => _generation;

  @override
  void initState() {
    super.initState();
    final engineId = ui.PlatformDispatcher.instance.engineId ?? 0;
    _nextViewCounter += 1;
    _viewId = 'view_${engineId}_$_nextViewCounter';
    _bridge = _resolveInitialBridge();
    _bridge.attachViewClient(_viewId, this);
    _retainInLists();
  }

  @override
  bool get wantKeepAlive => _retained.contains(this);

  void _retainInLists() {
    if (defaultTargetPlatform != TargetPlatform.iOS || !_isInList()) return;
    _retained.add(this);
    updateKeepAlive();
    if (_retained.length > _maxRetained) {
      final oldest = _retained.first;
      _retained.remove(oldest);
      oldest.updateKeepAlive();
    }
  }

  /// Whether a list contains this view. Inside a page view it would keep the
  /// whole page alive, which is the app's decision.
  bool _isInList() {
    var scrollable = context.findAncestorStateOfType<ScrollableState>();
    if (scrollable == null) return false;
    while (scrollable != null) {
      if (scrollable.position is PageMetrics) return false;
      scrollable = scrollable.context
          .findAncestorStateOfType<ScrollableState>();
    }
    return true;
  }

  /// What decides the natural size, apart from the space the parent offers.
  /// Text being edited is left out of the cache.
  List<Object?>? _sizeKey(BuildContext context) =>
      widget.componentId == NativeComponentIds.textField
      ? null
      : <Object?>[
          widget.componentId,
          _fontScaleOf(context),
          ...widget.propsSignature,
        ];

  NativePlatformBridge _resolveInitialBridge() {
    return widget.bridge ?? PigeonNativeBridge.instance;
  }

  void _rebindBridgeIfChanged() {
    final resolvedBridge =
        widget.bridge ??
        NativeBridgeScope.maybeOf(context) ??
        PigeonNativeBridge.instance;
    if (!identical(resolvedBridge, _bridge)) {
      _bridge.detachViewClient(_viewId);
      unawaited(_bridge.disposeView(_viewId));
      _bridge = resolvedBridge;
      _generation += 1;
      _revision = 0;
      _lastEventSequence = 0;
      _ackedEventSequence = 0;
      _activeActionId = '';
      _lastMeasuredRevision = 0;
      _measuredSize = null;
      _lastSyncedSignature = null;
      _capabilities = null;
      _bridge.attachViewClient(_viewId, this);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rebindBridgeIfChanged();
    unawaited(_syncState());
  }

  @override
  void didUpdateWidget(covariant NativeViewHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _rebindBridgeIfChanged();
    unawaited(_syncState());
  }

  @override
  void dispose() {
    _disposed = true;
    _retained.remove(this);
    _bridge.detachViewClient(_viewId);
    unawaited(_bridge.disposeView(_viewId));
    super.dispose();
  }

  bool get _stretchWidth => _hasTightWidth && widget.stretchesToTightWidth;

  double _fontScaleOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1.0);

  Future<void> _syncState() async {
    if (_disposed) return;
    if (_syncInFlight) {
      _pendingResync = true;
      return;
    }
    _syncInFlight = true;
    try {
      // Yield out of any synchronous build/didUpdateWidget/didChangeDependencies
      // phase before notifying listeners or calling setState().
      await Future<void>.microtask(() {});
      do {
        _pendingResync = false;
        await _performSyncPass();
      } while (_pendingResync && !_disposed);
    } finally {
      _syncInFlight = false;
    }
  }

  Future<void> _performSyncPass() async {
    if (_disposed || !mounted) return;

    if (widget.policy == NativeRenderPolicy.fallbackOnly) {
      _setMode(
        _HostMode.fallbackActive,
        fallbackContext: NativeFallbackContext(
          reason: NativeFallbackReason.policyFallbackOnly,
          capabilities:
              _capabilities ??
              NativeCapabilities.unsupported(
                engineId: ui.PlatformDispatcher.instance.engineId ?? 0,
              ),
        ),
      );
      return;
    }

    final caps = _capabilities ?? await _bridge.getCapabilities();
    if (_disposed || !mounted) return;
    _capabilities = caps;

    if (!caps.hasNativeRenderer || !_bridge.supportsPlatformViews) {
      _enterFallbackOrError(
        reason: NativeFallbackReason.unsupportedPlatform,
        code: NativeDiagnosticCode.unsupportedPlatform,
        message: 'Native rendering is unavailable on ${caps.osVersion}.',
        capabilities: caps,
      );
      return;
    }

    if (!caps.isCompatibleWithProtocol(kNativeUiProtocolMajor)) {
      _enterFallbackOrError(
        reason: NativeFallbackReason.unsupportedProtocol,
        code: NativeDiagnosticCode.unsupportedProtocol,
        message:
            'Protocol major mismatch: Dart expects $kNativeUiProtocolMajor, '
            'native reported ${caps.protocolMajor}.',
        capabilities: caps,
      );
      return;
    }

    if (!caps.supportsComponent(widget.componentId)) {
      _enterFallbackOrError(
        reason: NativeFallbackReason.unsupportedComponent,
        code: NativeDiagnosticCode.unsupportedCapability,
        message:
            'Backend ${caps.backend.name} does not advertise '
            '${widget.componentId}.',
        capabilities: caps,
      );
      return;
    }

    final themeData = NativeTheme.of(context);
    final textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final localeTag = Localizations.maybeLocaleOf(context)?.toLanguageTag();
    final fontScale = _fontScaleOf(context);

    final stretchWidth = _stretchWidth;

    final signature = <Object?>[
      _generation,
      stretchWidth,
      widget.componentId,
      widget.interactive,
      widget.fillsAvailableWidth,
      widget.fillsHeight,
      widget.semanticLabel,
      widget.semanticHint,
      widget.testId,
      textDirection,
      localeTag,
      fontScale,
      themeData,
      ...widget.propsSignature,
    ];

    if (_mode == _HostMode.nativeActive &&
        listEquals(_lastSyncedSignature, signature)) {
      return;
    }

    _revision += 1;
    final prevActionId = _activeActionId;
    // The action ID only changes when interactivity does, so an event already in
    // flight while Dart rebuilds (new label, new value) is not mistaken for one
    // belonging to a removed callback.
    if (!widget.interactive) {
      _activeActionId = '';
    } else if (_activeActionId.isEmpty) {
      _activeActionId = 'act_${_generation}_$_revision';
    }
    _lastSyncedSignature = signature;

    final config = WireMapper.buildViewConfig(
      viewId: _viewId,
      generation: _generation,
      revision: _revision,
      actionId: _activeActionId,
      enabled: widget.interactive,
      ackedEventSequence: _ackedEventSequence,
      fillWidth: stretchWidth || widget.fillsAvailableWidth,
      fillHeight: widget.fillsHeight,
      semanticLabel: widget.semanticLabel,
      semanticHint: widget.semanticHint,
      testId: widget.testId,
      maxConstraintWidth: _maxConstraintWidth,
      maxConstraintHeight: _maxConstraintHeight,
      textDirection: textDirection,
      localeTag: localeTag,
      fontScale: fontScale,
      themeData: themeData,
      props: widget.buildProps(
        NativePropsContext(
          textDirection: textDirection,
          stretchWidth: stretchWidth,
        ),
      ),
    );

    final isInitialActivation = _mode != _HostMode.nativeActive;
    final result = await _bridge.createOrUpdateView(config);
    if (_disposed || !mounted) return;

    if (!result.accepted) {
      _activeActionId = prevActionId;
      _lastSyncedSignature = null;
      final code = result.errorCode != null
          ? mapWireDiagnosticCode(result.errorCode!)
          : NativeDiagnosticCode.rendererFailure;
      _enterFallbackOrError(
        reason: NativeFallbackReason.rendererFailure,
        code: code,
        message:
            result.errorMessage ??
            'Native backend rejected ${widget.componentId} revision $_revision.',
        capabilities: caps,
      );
      return;
    }

    if (isInitialActivation) {
      _setMode(_HostMode.nativeActive);
    }
  }

  void _enterFallbackOrError({
    required NativeFallbackReason reason,
    required NativeDiagnosticCode code,
    required String message,
    required NativeCapabilities capabilities,
  }) {
    final diag = NativeDiagnostic(
      viewId: _viewId,
      code: code,
      message: message,
      platformVersion: capabilities.osVersion,
    );
    final shouldNotify =
        _lastError?.code != diag.code || _lastError?.message != diag.message;

    if (widget.policy == NativeRenderPolicy.nativePreferred) {
      _setMode(
        _HostMode.fallbackActive,
        fallbackContext: NativeFallbackContext(
          reason: reason,
          capabilities: capabilities,
          message: message,
        ),
        error: diag,
      );
    } else {
      _setMode(_HostMode.errorActive, error: diag);
    }
    if (shouldNotify) {
      widget.onDiagnostics?.call(diag);
    }
  }

  void _setMode(
    _HostMode next, {
    NativeFallbackContext? fallbackContext,
    NativeDiagnostic? error,
  }) {
    if (!mounted || _disposed) return;
    if (_mode == next &&
        _fallbackContext?.reason == fallbackContext?.reason &&
        _lastError?.message == error?.message) {
      return;
    }
    setState(() {
      _mode = next;
      _fallbackContext = fallbackContext;
      _lastError = error;
    });
  }

  void _handleConstraintBoundsChanged(
    double? maxWidth,
    double? maxHeight,
    bool hasTightWidth,
  ) {
    if (_disposed) return;
    // A window is zero sized for a moment at launch, and so is a collapsed
    // parent. Native rejects a zero bound, so it is sent as no bound.
    if (maxWidth != null && maxWidth <= 0) maxWidth = null;
    if (maxHeight != null && maxHeight <= 0) maxHeight = null;
    final tightnessChanged = _hasTightWidth != hasTightWidth;
    _hasTightWidth = hasTightWidth;
    _updateConstraintBounds(maxWidth, maxHeight);
    if (tightnessChanged && _lastSyncedSignature != null) {
      unawaited(_syncState());
    }
  }

  void _updateConstraintBounds(double? maxWidth, double? maxHeight) {
    final widthChanged =
        (_maxConstraintWidth == null) != (maxWidth == null) ||
        (_maxConstraintWidth != null &&
            maxWidth != null &&
            (_maxConstraintWidth! - maxWidth).abs() >= 0.5);
    final heightChanged =
        (_maxConstraintHeight == null) != (maxHeight == null) ||
        (_maxConstraintHeight != null &&
            maxHeight != null &&
            (_maxConstraintHeight! - maxHeight).abs() >= 0.5);
    if (!widthChanged && !heightChanged) return;

    _maxConstraintWidth = maxWidth;
    _maxConstraintHeight = maxHeight;

    if (_mode == _HostMode.nativeActive) {
      _revision += 1;
      unawaited(
        _bridge.updateViewConstraints(
          viewId: _viewId,
          generation: _generation,
          revision: _revision,
          maxWidth: maxWidth,
          maxHeight: maxHeight,
        ),
      );
    }
  }

  /// Sends the current value again once the app had a frame to react.
  void _resyncAfterNextFrame() {
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (_disposed || !mounted) return;
        _lastSyncedSignature = null;
        unawaited(_syncState());
      })
      ..ensureVisualUpdate();
  }

  @override
  void handleEvent(WireViewEvent event) {
    if (_disposed || !mounted) return;
    // Acknowledge even events rejected below; otherwise native would wait
    // forever for an answer and keep its optimistic value.
    if (event.generation == _generation &&
        event.eventSequence > _ackedEventSequence) {
      _ackedEventSequence = event.eventSequence;
      if (widget.hasControlledValue) _resyncAfterNextFrame();
    }
    if (event.generation != _generation ||
        event.eventSequence <= _lastEventSequence ||
        event.actionId.isEmpty ||
        event.actionId != _activeActionId) {
      widget.onDiagnostics?.call(
        NativeDiagnostic(
          viewId: _viewId,
          code: NativeDiagnosticCode.staleViewOrEvent,
          message:
              'Ignored stale ${widget.componentId} event '
              '(gen=${event.generation}, seq=${event.eventSequence}).',
          platformVersion: _capabilities?.osVersion ?? 'unknown',
        ),
      );
      return;
    }
    _lastEventSequence = event.eventSequence;
    if (widget.interactive) {
      widget.onEvent(event.payload);
    }
  }

  @override
  void handleMeasuredSizeChanged({
    required int generation,
    required int revision,
    required double width,
    required double height,
  }) {
    if (_disposed || !mounted) return;
    if (generation != _generation || revision < _lastMeasuredRevision) {
      return;
    }
    if (!width.isFinite || !height.isFinite || width <= 0 || height <= 0) {
      return;
    }

    _lastMeasuredRevision = revision;
    final prev = _measuredSize;
    if (prev != null &&
        (prev.width - width).abs() < 0.5 &&
        (prev.height - height).abs() < 0.5) {
      return;
    }
    final size = Size(width, height);
    setState(() => _measuredSize = size);
    final key = _sizeKey(context);
    if (key != null) MeasuredSizeCache.of(_bridge)[key] = size;
  }

  @override
  void handleDiagnostic(NativeDiagnostic diagnostic) {
    if (_disposed) return;
    widget.onDiagnostics?.call(diagnostic);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    var estimatedSize = widget.estimateSize(_fontScaleOf(context));
    if (_measuredSize == null) {
      final key = _sizeKey(context);
      if (key != null) {
        estimatedSize = MeasuredSizeCache.of(_bridge)[key] ?? estimatedSize;
      }
    }

    switch (_mode) {
      case _HostMode.resolving:
        // Learn the parent constraints before the first native configuration so
        // tight widths do not cost a second round trip.
        return _IntrinsicNativeBox(
          measuredSize: null,
          estimatedSize: estimatedSize,
          fillWidth: widget.fillsAvailableWidth,
          onConstraintBoundsChanged: _handleConstraintBoundsChanged,
        );
      case _HostMode.nativeActive:
        final platformView = _bridge.buildPlatformView(
          context: context,
          viewId: _viewId,
          layoutDirection: textDirection,
          androidCompositionMode: widget.androidCompositionMode,
          hitTestBehavior: widget.hitTestBehavior,
          gestureRecognizers: widget.gestureRecognizers,
          onPlatformViewCreated: () {
            if (_disposed) return;
            if (_maxConstraintWidth != null || _maxConstraintHeight != null) {
              _revision += 1;
              unawaited(
                _bridge.updateViewConstraints(
                  viewId: _viewId,
                  generation: _generation,
                  revision: _revision,
                  maxWidth: _maxConstraintWidth,
                  maxHeight: _maxConstraintHeight,
                ),
              );
            }
          },
        );
        return _IntrinsicNativeBox(
          measuredSize: _measuredSize,
          estimatedSize: estimatedSize,
          fillWidth: widget.fillsAvailableWidth,
          onConstraintBoundsChanged: _handleConstraintBoundsChanged,
          child: platformView,
        );
      case _HostMode.fallbackActive:
        final fallback = widget.fallbackBuilder;
        final info = _fallbackContext;
        if (fallback != null && info != null) {
          return fallback(context, info);
        }
        return widget.defaultFallbackBuilder(context, estimatedSize);
      case _HostMode.errorActive:
        final diag = _lastError;
        return ColoredBox(
          key: const ValueKey<String>('native_ui_kit_error'),
          color: const Color(0x1AFF3B30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              diag?.message ?? '${widget.componentId} error',
              textDirection: textDirection,
            ),
          ),
        );
    }
  }
}

typedef _ConstraintBoundsCallback = void Function(
  double? maxWidth,
  double? maxHeight,
  bool hasTightWidth,
);

class _IntrinsicNativeBox extends SingleChildRenderObjectWidget {
  const _IntrinsicNativeBox({
    required this.measuredSize,
    required this.estimatedSize,
    required this.fillWidth,
    required this.onConstraintBoundsChanged,
    super.child,
  });

  final Size? measuredSize;
  final Size estimatedSize;
  final bool fillWidth;
  final _ConstraintBoundsCallback onConstraintBoundsChanged;

  @override
  _RenderIntrinsicNativeBox createRenderObject(BuildContext context) {
    return _RenderIntrinsicNativeBox(
      measuredSize,
      estimatedSize,
      fillWidth,
      onConstraintBoundsChanged,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderIntrinsicNativeBox renderObject,
  ) {
    renderObject
      ..measuredSize = measuredSize
      ..estimatedSize = estimatedSize
      ..fillWidth = fillWidth
      ..onConstraintBoundsChanged = onConstraintBoundsChanged;
  }
}

class _RenderIntrinsicNativeBox extends RenderShiftedBox {
  _RenderIntrinsicNativeBox(
    this._measuredSize,
    this._estimatedSize,
    this._fillWidth,
    this.onConstraintBoundsChanged,
  ) : super(null);

  Size? _measuredSize;
  Size _estimatedSize;
  bool _fillWidth;
  _ConstraintBoundsCallback onConstraintBoundsChanged;

  double? _lastNotifiedMaxW;
  double? _lastNotifiedMaxH;
  bool _lastNotifiedTightWidth = false;
  bool _callbackScheduled = false;

  set measuredSize(Size? value) {
    if (_measuredSize == value) return;
    _measuredSize = value;
    markNeedsLayout();
  }

  set estimatedSize(Size value) {
    if (_estimatedSize == value) return;
    _estimatedSize = value;
    if (_measuredSize == null) {
      markNeedsLayout();
    }
  }

  set fillWidth(bool value) {
    if (_fillWidth == value) return;
    _fillWidth = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      (_measuredSize ?? _estimatedSize).width;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      (_measuredSize ?? _estimatedSize).width;

  @override
  double computeMinIntrinsicHeight(double width) =>
      (_measuredSize ?? _estimatedSize).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      (_measuredSize ?? _estimatedSize).height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _resolveSize(constraints);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => null;

  Size _resolveSize(BoxConstraints constraints) {
    final target = _measuredSize ?? _estimatedSize;
    final desiredWidth = _fillWidth && constraints.hasBoundedWidth
        ? constraints.maxWidth
        : target.width;
    final desiredHeight = target.height;

    final resolvedWidth = constraints.hasTightWidth
        ? constraints.maxWidth
        : constraints.constrainWidth(desiredWidth);
    final resolvedHeight = constraints.hasTightHeight
        ? constraints.maxHeight
        : constraints.constrainHeight(desiredHeight);

    return Size(resolvedWidth, resolvedHeight);
  }

  @override
  void performLayout() {
    size = _resolveSize(constraints);
    if (child != null) {
      child!.layout(BoxConstraints.tight(size), parentUsesSize: false);
      (child!.parentData! as BoxParentData).offset = Offset.zero;
    }

    // The parent dictates the size, so the native size does not matter. Skipping
    // it keeps an animated parent, like a collapsing bar, off the bridge.
    if (constraints.isTight && _lastNotifiedTightWidth) return;

    final maxW = constraints.hasBoundedWidth ? constraints.maxWidth : null;
    final maxH = constraints.hasBoundedHeight ? constraints.maxHeight : null;

    final wChanged =
        (_lastNotifiedMaxW == null) != (maxW == null) ||
        (_lastNotifiedMaxW != null &&
            maxW != null &&
            (_lastNotifiedMaxW! - maxW).abs() >= 0.5);
    final hChanged =
        (_lastNotifiedMaxH == null) != (maxH == null) ||
        (_lastNotifiedMaxH != null &&
            maxH != null &&
            (_lastNotifiedMaxH! - maxH).abs() >= 0.5);

    final tightWidth = constraints.hasTightWidth && maxW != null;
    final tightChanged = _lastNotifiedTightWidth != tightWidth;

    if (wChanged || hChanged || tightChanged) {
      _lastNotifiedMaxW = maxW;
      _lastNotifiedMaxH = maxH;
      _lastNotifiedTightWidth = tightWidth;
      if (_callbackScheduled) return;
      _callbackScheduled = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _callbackScheduled = false;
        onConstraintBoundsChanged(
          _lastNotifiedMaxW,
          _lastNotifiedMaxH,
          _lastNotifiedTightWidth,
        );
      });
    }
  }
}

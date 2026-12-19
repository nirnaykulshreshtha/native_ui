import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'src/bridge/messages.g.dart';
import 'src/bridge/native_bridge.dart';
import 'src/bridge/protocol_constants.dart';
import 'src/catalog/capabilities.dart';
import 'src/fallback/fallback_policy.dart';

export 'src/platform/native_view_host.dart' show NativeBridgeScope;

/// In-memory record of a native view managed by [FakeNativeBridge].
class FakeRecordedView {
  FakeRecordedView({required this.config, required this.size});

  /// Most recent typed Pigeon config sent from Dart.
  WireViewConfig config;

  /// Button-specific props; throws when this view is another component.
  WireButtonProps get button => config.props as WireButtonProps;

  /// Simulated native intrinsic size reported to Dart.
  Size size;

  /// Monotonically increasing native event sequence counter.
  int nextEventSequence = 0;

  /// Parent constraint bounds forwarded via `updateViewConstraints`.
  double? lastMaxWidth;

  /// Parent constraint bounds forwarded via `updateViewConstraints`.
  double? lastMaxHeight;
}

/// Deterministic in-memory [NativePlatformBridge] for widget & contract tests.
class FakeNativeBridge extends NativePlatformBridge {
  /// Creates a fake bridge simulating either [NativeBackendKind.compose] or
  /// [NativeBackendKind.swiftui] capabilities.
  FakeNativeBridge({
    NativeCapabilities? capabilities,
    this.autoReportIntrinsicSize = true,
  }) : _capabilities =
           capabilities ??
           NativeCapabilities(
             backend: NativeBackendKind.fake,
             backendVersion: 'fake-1.0.0',
             osVersion: 'test',
             engineId: 1,
             protocolMajor: kNativeUiProtocolMajor,
             protocolMinor: kNativeUiProtocolMinor,
             supportedComponents: NativeComponentIds.all,
             supportedFeatures: const <String>{
               NativeFeatureFlags.liquidGlass,
               NativeFeatureFlags.liquidGlassStyleInit,
               NativeFeatureFlags.material3,
               NativeFeatureFlags.material3Expressive,
               NativeFeatureFlags.dynamicColor,
             },
           );

  final NativeCapabilities _capabilities;

  /// Whether `createOrUpdateView` automatically reports a deterministic
  /// intrinsic size back to Dart.
  final bool autoReportIntrinsicSize;

  final Map<String, NativeViewClient> _clients = <String, NativeViewClient>{};
  final Map<String, FakeRecordedView> _views = <String, FakeRecordedView>{};

  /// View IDs disposed via [disposeView].
  final List<String> disposedViewIds = <String>[];

  /// Optional test hook to reject the next `createOrUpdateView` call.
  WireApplyResult? nextApplyOverride;

  @override
  bool get supportsPlatformViews => true;

  /// Currently active native view IDs.
  Iterable<String> get activeViewIds => _views.keys;

  /// Looks up the latest recorded config for [viewId].
  FakeRecordedView? viewFor(String viewId) => _views[viewId];

  /// Returns all active recorded views.
  List<FakeRecordedView> get allViews => _views.values.toList(growable: false);

  @override
  Future<NativeCapabilities> getCapabilities({
    bool forceRefresh = false,
  }) async {
    return _capabilities;
  }

  @override
  void attachViewClient(String viewId, NativeViewClient client) {
    _clients[viewId] = client;
  }

  @override
  void detachViewClient(String viewId) {
    _clients.remove(viewId);
  }

  @override
  Future<WireApplyResult> createOrUpdateView(WireViewConfig config) async {
    final override = nextApplyOverride;
    if (override != null) {
      nextApplyOverride = null;
      return override;
    }

    final existing = _views[config.viewId];
    final computedSize = _estimateNativeSize(config.props);
    if (existing != null) {
      existing.config = config;
      existing.size = computedSize;
    } else {
      _views[config.viewId] = FakeRecordedView(
        config: config,
        size: computedSize,
      );
    }

    if (autoReportIntrinsicSize) {
      _clients[config.viewId]?.handleMeasuredSizeChanged(
        generation: config.generation,
        revision: config.revision,
        width: computedSize.width,
        height: computedSize.height,
      );
    }

    return WireApplyResult(accepted: true);
  }

  @override
  Future<void> updateViewConstraints({
    required String viewId,
    required int generation,
    required int revision,
    double? maxWidth,
    double? maxHeight,
  }) async {
    final view = _views[viewId];
    if (view == null) return;
    view
      ..lastMaxWidth = maxWidth
      ..lastMaxHeight = maxHeight;
    if (autoReportIntrinsicSize) {
      _clients[viewId]?.handleMeasuredSizeChanged(
        generation: generation,
        revision: revision,
        width: view.size.width,
        height: view.size.height,
      );
    }
  }

  @override
  Future<void> disposeView(String viewId) async {
    _views.remove(viewId);
    disposedViewIds.add(viewId);
  }

  @override
  Widget buildPlatformView({
    required BuildContext context,
    required String viewId,
    required TextDirection layoutDirection,
    required AndroidCompositionMode androidCompositionMode,
    required PlatformViewHitTestBehavior hitTestBehavior,
    required Set<Factory<OneSequenceGestureRecognizer>> gestureRecognizers,
    required VoidCallback onPlatformViewCreated,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onPlatformViewCreated();
    });
    final label = switch (_views[viewId]?.config.props) {
      WireButtonProps(:final label?) => label,
      _ => '',
    };
    return SizedBox.expand(
      key: ValueKey<String>('fake_native_view_$viewId'),
      child: Center(child: Text(label, textDirection: layoutDirection)),
    );
  }

  /// Simulates a native button tap on [viewId].
  void simulateTap(
    String viewId, {
    int? generationOverride,
    int? eventSequenceOverride,
    String? actionIdOverride,
  }) => simulateEvent(
    viewId,
    WirePressedEvent(),
    generationOverride: generationOverride,
    eventSequenceOverride: eventSequenceOverride,
    actionIdOverride: actionIdOverride,
  );

  /// Simulates native emitting [payload] for [viewId].
  void simulateEvent(
    String viewId,
    WireEventPayload payload, {
    int? generationOverride,
    int? eventSequenceOverride,
    String? actionIdOverride,
  }) {
    final view = _views[viewId];
    final client = _clients[viewId];
    if (view == null || client == null) return;
    view.nextEventSequence += 1;
    client.handleEvent(
      WireViewEvent(
        viewId: viewId,
        generation: generationOverride ?? view.config.generation,
        revision: view.config.revision,
        eventSequence: eventSequenceOverride ?? view.nextEventSequence,
        actionId: actionIdOverride ?? view.config.actionId,
        payload: payload,
      ),
    );
  }

  /// Simulates native reporting a new intrinsic size for [viewId].
  void simulateMeasuredSize(
    String viewId,
    Size size, {
    int? generationOverride,
    int? revisionOverride,
  }) {
    final view = _views[viewId];
    final client = _clients[viewId];
    if (view == null || client == null) return;
    view.size = size;
    client.handleMeasuredSizeChanged(
      generation: generationOverride ?? view.config.generation,
      revision: revisionOverride ?? view.config.revision,
      width: size.width,
      height: size.height,
    );
  }

  Size _estimateNativeSize(WireComponentProps props) => switch (props) {
    WireButtonProps() => _estimateButtonSize(props),
    WireTextProps(:final text) => Size((text.length * 9.0).clamp(8, 360), 22),
    WireIconProps(:final size) => Size.square(size),
    WireDividerProps() => const Size(1, 1),
    WireSurfaceProps() => const Size(48, 48),
    WireAppBarProps(:final topInset) => Size(360, 64 + topInset),
    WireDestinationsProps(:final kind, :final bottomInset) => switch (kind) {
      WireDestinationsKind.bottomBar => Size(360, 80 + bottomInset),
      WireDestinationsKind.rail => const Size(96, 360),
      WireDestinationsKind.tabs => const Size(360, 48),
    },
    WireToolbarProps(:final items, :final bottomInset) => Size(
      items.length * 52 + 16,
      64 + bottomInset,
    ),
    WireListSectionProps(:final rows) => Size(360, rows.length * 56),
    WireToggleProps(:final label) => Size(56 + (label?.length ?? 0) * 9, 48),
    WireChipProps(:final label) => Size(40 + label.length * 9, 48),
    WireIconButtonProps() => const Size(48, 48),
    WireSliderProps() || WireStepperProps() => const Size(320, 48),
    WirePickerProps(:final kind, :final options) => switch (kind) {
      WirePickerKind.radio => Size(320, options.length * 48),
      WirePickerKind.wheel => const Size(320, 200),
      _ => const Size(320, 48),
    },
    WireButtonGroupProps(:final items) => Size(items.length * 72, 48),
    WireMenuProps(:final label) => Size(48 + (label?.length ?? 0) * 9, 48),
    WireFabProps(:final label) => Size(56 + (label?.length ?? 0) * 9, 56),
    WireTextFieldProps(:final minLines) => Size(320, 32 + minLines * 24),
    WireDateProps(:final display) => Size(
      340,
      display == WireDateDisplay.compact ? 48 : 400,
    ),
    WireProgressProps(:final kind) =>
      kind == WireProgressKind.linear ? const Size(320, 8) : const Size(48, 48),
    WireBadgeProps(:final label) => Size(16 + (label?.length ?? 0) * 8, 18),
    WireBannerProps() => const Size(320, 64),
    WireRichTextProps() => const Size(320, 24),
    WireImageProps() => const Size(100, 100),
    WireCarouselProps(:final height) => Size(360, height),
    WireDialogProps() => const Size(360, 640),
  };

  Size _estimateButtonSize(WireButtonProps config) {
    final baseHeight = switch (config.androidOptions?.size) {
      WireAndroidButtonSize.extraSmall => 32.0,
      WireAndroidButtonSize.small => 40.0,
      WireAndroidButtonSize.medium => 56.0,
      WireAndroidButtonSize.large => 96.0,
      WireAndroidButtonSize.extraLarge => 136.0,
      null => switch (config.iosOptions?.controlSize) {
        WireIosControlSize.mini => 28.0,
        WireIosControlSize.small => 34.0,
        WireIosControlSize.regular => 44.0,
        WireIosControlSize.large => 52.0,
        WireIosControlSize.extraLarge => 60.0,
        null => 44.0,
      },
    };
    final labelLen = config.label?.length ?? 0;
    final iconExtra = config.icon != null ? 24.0 : 0.0;
    final width = (labelLen * 9.0 + 36.0 + iconExtra).clamp(48.0, 360.0);
    return Size(width, baseHeight);
  }
}

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../catalog/capabilities.dart';
import '../fallback/fallback_policy.dart';
import 'messages.g.dart';
import 'platform_support_stub.dart'
    if (dart.library.io) 'platform_support_io.dart';
import 'protocol_constants.dart';

/// Listener registered per active native view instance to receive typed native
/// events, intrinsic size updates, and diagnostics.
abstract interface class NativeViewClient {
  /// Current view instance generation.
  int get generation;

  /// Handles a typed user event emitted by native.
  void handleEvent(WireViewEvent event);

  /// Handles an intrinsic size measurement emitted by native.
  void handleMeasuredSizeChanged({
    required int generation,
    required int revision,
    required double width,
    required double height,
  });

  /// Handles a diagnostic emitted for this view.
  void handleDiagnostic(NativeDiagnostic diagnostic);
}

/// Abstract platform bridge boundary between Dart widgets and native backends.
///
/// Production code uses [PigeonNativeBridge.instance]; widget tests can inject
/// `FakeNativeBridge` via `NativeBridgeScope` or widget `bridge` parameter.
abstract class NativePlatformBridge {
  /// Whether this bridge can build real or fake platform surfaces on the
  /// current target.
  bool get supportsPlatformViews;

  /// Queries backend capabilities (cached per bridge unless [forceRefresh]).
  Future<NativeCapabilities> getCapabilities({bool forceRefresh = false});

  /// Reads the platform's semantic colors, or null without a backend.
  Future<WireColors?> getColors(WireThemeContext theme) async => null;

  /// Registers a view client for receiving native events and size updates.
  void attachViewClient(String viewId, NativeViewClient client);

  /// Unregisters a view client upon widget disposal.
  void detachViewClient(String viewId);

  /// Creates or updates a native view instance with [config].
  Future<WireApplyResult> createOrUpdateView(WireViewConfig config);

  /// Notifies native of new parent layout constraint limits for re-measurement.
  Future<void> updateViewConstraints({
    required String viewId,
    required int generation,
    required int revision,
    double? maxWidth,
    double? maxHeight,
  });

  /// Disposes the native view instance idempotently.
  Future<void> disposeView(String viewId);

  /// Builds the platform view widget (or test placeholder when using fake).
  Widget buildPlatformView({
    required BuildContext context,
    required String viewId,
    required TextDirection layoutDirection,
    required AndroidCompositionMode androidCompositionMode,
    required PlatformViewHitTestBehavior hitTestBehavior,
    required Set<Factory<OneSequenceGestureRecognizer>> gestureRecognizers,
    required VoidCallback onPlatformViewCreated,
  });
}

/// Default Pigeon-backed bridge communicating with Kotlin/Compose on Android
/// and Swift/SwiftUI on iOS.
class PigeonNativeBridge extends NativePlatformBridge
    implements NativeUiFlutterApi {
  PigeonNativeBridge._()
    : _hostApi = NativeUiHostApi(),
      _engineId = ui.PlatformDispatcher.instance.engineId ?? 0 {
    NativeUiFlutterApi.setUp(this);
  }

  /// Engine-isolate singleton instance.
  static final PigeonNativeBridge instance = PigeonNativeBridge._();

  final NativeUiHostApi _hostApi;
  final int _engineId;
  final Map<String, NativeViewClient> _clients = <String, NativeViewClient>{};

  NativeCapabilities? _cachedCapabilities;
  Future<NativeCapabilities>? _pendingCapabilities;

  @override
  bool get supportsPlatformViews => !kIsWeb && isMobileHostPlatform;

  @override
  Future<NativeCapabilities> getCapabilities({bool forceRefresh = false}) {
    if (!forceRefresh && _cachedCapabilities != null) {
      return Future<NativeCapabilities>.value(_cachedCapabilities);
    }
    if (!forceRefresh && _pendingCapabilities != null) {
      return _pendingCapabilities!;
    }
    if (!supportsPlatformViews) {
      final unsupported = NativeCapabilities.unsupported(
        engineId: _engineId,
        osVersion: kIsWeb ? 'web' : hostOperatingSystem,
      );
      _cachedCapabilities = unsupported;
      return Future<NativeCapabilities>.value(unsupported);
    }

    final future = _fetchCapabilities();
    _pendingCapabilities = future;
    return future;
  }

  @override
  Future<WireColors?> getColors(WireThemeContext theme) async {
    if (!supportsPlatformViews) return null;
    try {
      return await _hostApi.getColors(theme);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  NativeCapabilities _cacheUnsupported(String suffix) {
    final fallback = NativeCapabilities.unsupported(
      engineId: _engineId,
      osVersion: '${defaultTargetPlatform.name} ($suffix)',
    );
    _cachedCapabilities = fallback;
    return fallback;
  }

  Future<NativeCapabilities> _fetchCapabilities() async {
    try {
      final wire = await _hostApi.getCapabilities();
      final caps = NativeCapabilities(
        backend: switch (wire.backend) {
          WireBackendKind.compose => NativeBackendKind.compose,
          WireBackendKind.swiftui => NativeBackendKind.swiftui,
          WireBackendKind.fake => NativeBackendKind.fake,
          WireBackendKind.unsupported => NativeBackendKind.unsupported,
        },
        backendVersion: wire.backendVersion,
        osVersion: wire.osVersion,
        engineId: wire.engineId,
        protocolMajor: wire.protocolMajor,
        protocolMinor: wire.protocolMinor,
        supportedComponents: wire.supportedComponents.toSet(),
        supportedFeatures: wire.supportedFeatures.toSet(),
      );
      _cachedCapabilities = caps;
      return caps;
    } on MissingPluginException {
      return _cacheUnsupported('no plugin');
    } on PlatformException catch (error) {
      if (error.code == 'channel-error') {
        return _cacheUnsupported('no plugin');
      }
      rethrow;
    } finally {
      _pendingCapabilities = null;
    }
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
    try {
      return await _hostApi.createOrUpdateView(config);
    } on MissingPluginException catch (error) {
      return WireApplyResult(
        accepted: false,
        errorCode: WireDiagnosticCode.unsupportedPlatform,
        errorMessage: error.message ?? 'Native plugin channel unavailable.',
      );
    } on PlatformException catch (error) {
      return WireApplyResult(
        accepted: false,
        errorCode: WireDiagnosticCode.bridgeFailure,
        errorMessage: error.message ?? error.code,
      );
    }
  }

  @override
  Future<void> updateViewConstraints({
    required String viewId,
    required int generation,
    required int revision,
    double? maxWidth,
    double? maxHeight,
  }) async {
    try {
      await _hostApi.updateViewConstraints(
        viewId,
        generation,
        revision,
        maxWidth,
        maxHeight,
      );
    } on MissingPluginException {
      // Headless widget tests without registered native channels ignore safely.
    } on PlatformException {
      // Headless widget tests or detached engines ignore constraint updates safely.
    }
  }

  @override
  Future<void> disposeView(String viewId) async {
    try {
      await _hostApi.disposeView(viewId);
    } on MissingPluginException {
      // Headless widget tests without registered native channels ignore safely.
    } on PlatformException {
      // Disposal must remain idempotent and never crash teardown.
    }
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
    final creationParams = <String, Object>{'viewId': viewId};

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return UiKitView(
        viewType: kNativeUiViewType,
        layoutDirection: layoutDirection,
        creationParams: creationParams,
        creationParamsCodec: const StandardMessageCodec(),
        hitTestBehavior: hitTestBehavior,
        gestureRecognizers: gestureRecognizers,
        onPlatformViewCreated: (_) => onPlatformViewCreated(),
      );
    }

    return PlatformViewLink(
      viewType: kNativeUiViewType,
      surfaceFactory: (context, controller) {
        return AndroidViewSurface(
          controller: controller as AndroidViewController,
          gestureRecognizers: gestureRecognizers,
          hitTestBehavior: hitTestBehavior,
        );
      },
      onCreatePlatformView: (params) {
        final AndroidViewController controller;
        switch (androidCompositionMode) {
          case AndroidCompositionMode.surfaceHybrid:
            controller = PlatformViewsService.initSurfaceAndroidView(
              id: params.id,
              viewType: kNativeUiViewType,
              layoutDirection: layoutDirection,
              creationParams: creationParams,
              creationParamsCodec: const StandardMessageCodec(),
              onFocus: () => params.onFocusChanged(true),
            );
          case AndroidCompositionMode.expensiveHybrid:
            controller = PlatformViewsService.initExpensiveAndroidView(
              id: params.id,
              viewType: kNativeUiViewType,
              layoutDirection: layoutDirection,
              creationParams: creationParams,
              creationParamsCodec: const StandardMessageCodec(),
              onFocus: () => params.onFocusChanged(true),
            );
        }
        return controller
          ..addOnPlatformViewCreatedListener((id) {
            params.onPlatformViewCreated(id);
            onPlatformViewCreated();
          })
          ..create();
      },
    );
  }

  @override
  void onViewEvent(WireViewEvent event) {
    _clients[event.viewId]?.handleEvent(event);
  }

  @override
  void onMeasuredSizeChanged(
    String viewId,
    int generation,
    int revision,
    double width,
    double height,
  ) {
    final client = _clients[viewId];
    if (client == null) return;
    client.handleMeasuredSizeChanged(
      generation: generation,
      revision: revision,
      width: width,
      height: height,
    );
  }

  @override
  void onDiagnostic(WireDiagnostic diagnostic) {
    final converted = NativeDiagnostic(
      viewId: diagnostic.viewId,
      code: mapWireDiagnosticCode(diagnostic.code),
      message: diagnostic.message,
      platformVersion: diagnostic.platformVersion,
    );
    final viewId = diagnostic.viewId;
    if (viewId != null) {
      _clients[viewId]?.handleDiagnostic(converted);
    }
  }
}

/// Converts a generated [WireDiagnosticCode] into public [NativeDiagnosticCode].
NativeDiagnosticCode mapWireDiagnosticCode(WireDiagnosticCode code) {
  return switch (code) {
    WireDiagnosticCode.unsupportedPlatform =>
      NativeDiagnosticCode.unsupportedPlatform,
    WireDiagnosticCode.unsupportedCapability =>
      NativeDiagnosticCode.unsupportedCapability,
    WireDiagnosticCode.unsupportedProtocol =>
      NativeDiagnosticCode.unsupportedProtocol,
    WireDiagnosticCode.invalidPayload => NativeDiagnosticCode.invalidPayload,
    WireDiagnosticCode.staleViewOrEvent =>
      NativeDiagnosticCode.staleViewOrEvent,
    WireDiagnosticCode.bridgeFailure => NativeDiagnosticCode.bridgeFailure,
    WireDiagnosticCode.rendererFailure => NativeDiagnosticCode.rendererFailure,
    WireDiagnosticCode.lifecycleMisuse => NativeDiagnosticCode.lifecycleMisuse,
    WireDiagnosticCode.measurementFailure =>
      NativeDiagnosticCode.measurementFailure,
  };
}

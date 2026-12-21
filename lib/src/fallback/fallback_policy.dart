import 'package:flutter/widgets.dart';

import '../catalog/capabilities.dart';

/// Policy governing native rendering vs fallback rendering when a native
/// backend is unavailable (e.g., Web, Desktop, or headless `flutter test`).
enum NativeRenderPolicy {
  /// Require a compatible native backend (`compose`, `swiftui`, or injected fake).
  /// Displays a diagnostic error widget if native rendering is unavailable.
  nativeOnly,

  /// Use native rendering whenever available; fall back cleanly on unsupported
  /// targets or headless widget tests.
  nativePreferred,

  /// Always bypass native platform views and use the fallback path.
  fallbackOnly,
}

/// Android platform-view composition strategy for native-backed widgets.
enum AndroidCompositionMode {
  /// Texture-Layer Hybrid Composition (`initSurfaceAndroidView`), recommended
  /// default for performance and scrolling.
  surfaceHybrid,

  /// Virtual-display / expensive Hybrid Composition (`initExpensiveAndroidView`)
  /// for z-order or shadow edge cases.
  expensiveHybrid,
}

/// Reason why fallback rendering became active.
enum NativeFallbackReason {
  /// Current host platform does not provide a native backend.
  unsupportedPlatform,

  /// Major protocol mismatch between Dart and native backend.
  unsupportedProtocol,

  /// Backend does not advertise support for this component.
  unsupportedComponent,

  /// Native backend rejected the widget configuration.
  rendererFailure,

  /// Caller explicitly selected [NativeRenderPolicy.fallbackOnly].
  policyFallbackOnly,
}

/// Context passed to a [NativeFallbackBuilder].
@immutable
class NativeFallbackContext {
  /// Creates fallback context details.
  const NativeFallbackContext({
    required this.reason,
    required this.capabilities,
    this.message,
  });

  /// Reason fallback rendering is active.
  final NativeFallbackReason reason;

  /// Negotiated capabilities (or unsupported descriptor).
  final NativeCapabilities capabilities;

  /// Optional human-readable explanation.
  final String? message;
}

/// Signature for an explicit fallback widget builder.
typedef NativeFallbackBuilder = Widget Function(
  BuildContext context,
  NativeFallbackContext info,
);

/// Structured diagnostic codes emitted by `native_ui_kit`.
enum NativeDiagnosticCode {
  /// Current OS/platform has no registered native backend.
  unsupportedPlatform,

  /// Requested platform capability (such as iOS 26 Liquid Glass) unavailable.
  unsupportedCapability,

  /// Major protocol mismatch between Dart and native plugin.
  unsupportedProtocol,

  /// Invalid widget configuration payload rejected at boundary.
  invalidPayload,

  /// Stale or disposed view/event ignored safely.
  staleViewOrEvent,

  /// Pigeon transport failure.
  bridgeFailure,

  /// Native Compose/SwiftUI host failure.
  rendererFailure,

  /// Lifecycle misuse or unexpected disposal timing.
  lifecycleMisuse,

  /// Intrinsic size measurement error.
  measurementFailure,
}

/// Structured diagnostic payload emitted by `native_ui_kit`.
@immutable
class NativeDiagnostic {
  /// Creates a diagnostic record.
  const NativeDiagnostic({
    this.viewId,
    required this.code,
    required this.message,
    required this.platformVersion,
  });

  /// Associated native view identifier, if scoped to one widget instance.
  final String? viewId;

  /// Stable diagnostic classification code.
  final NativeDiagnosticCode code;

  /// Safe diagnostic message (never contains sensitive user input).
  final String message;

  /// Reported OS/platform version string.
  final String platformVersion;

  @override
  String toString() =>
      'NativeDiagnostic(${code.name}, viewId: $viewId, platform: $platformVersion): $message';
}

/// Listener receiving structured diagnostics from `native_ui_kit` widgets.
typedef NativeDiagnosticsCallback = void Function(NativeDiagnostic diagnostic);

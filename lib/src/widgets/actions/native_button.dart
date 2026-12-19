import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../bridge/native_bridge.dart';
import '../../fallback/fallback_policy.dart';
import '../../platform/native_button_host.dart';
import '../../tokens/native_tokens.dart';
import 'native_button_options.dart';

/// Native interactive button widget rendered with **Jetpack Compose Material 3
/// & Material 3 Expressive** on Android and **SwiftUI & Apple Liquid Glass**
/// on iOS.
///
/// [NativeButton] is a standard Flutter [Widget] that participates naturally in
/// Flutter layouts (`Row`, `Column`, `Wrap`, `ListView`, `Center`, `SizedBox`)
/// via native intrinsic measurement.
class NativeButton extends StatelessWidget {
  /// Creates a native interactive button.
  ///
  /// At least one of [label] or [icon] must be non-null.
  const NativeButton({
    super.key,
    this.label,
    this.icon,
    this.iconPosition = NativeButtonIconPosition.leading,
    this.onPressed,
    this.variant = NativeButtonVariant.automatic,
    this.enabled = true,
    this.loading = false,
    this.tintColor,
    this.semanticLabel,
    this.semanticHint,
    this.testId,
    this.ios,
    this.android,
    this.policy = NativeRenderPolicy.nativePreferred,
    this.fallbackBuilder,
    this.onDiagnostics,
    this.gestureRecognizers = const <Factory<OneSequenceGestureRecognizer>>{},
    this.bridge,
  }) : assert(
         label != null || icon != null,
         'NativeButton requires either label or icon to be non-null.',
       );

  /// Visible button label text.
  final String? label;

  /// Optional semantic icon displayed alongside [label] (or standalone for an
  /// icon button).
  final NativeIconToken? icon;

  /// Placement of [icon] relative to [label].
  final NativeButtonIconPosition iconPosition;

  /// Callback invoked when the user activates the button natively.
  ///
  /// When `null`, the button is rendered disabled natively.
  final VoidCallback? onPressed;

  /// Cross-platform visual emphasis variant.
  final NativeButtonVariant variant;

  /// Whether user interaction is enabled.
  final bool enabled;

  /// Whether to render an inline native loading spinner and block taps.
  final bool loading;

  /// Cross-platform accent/container tint override.
  final Color? tintColor;

  /// Accessibility label override exposed to VoiceOver / TalkBack.
  final String? semanticLabel;

  /// Accessibility hint exposed to VoiceOver / TalkBack.
  final String? semanticHint;

  /// Deterministic UI test identifier (`accessibilityIdentifier` on iOS,
  /// `Modifier.testTag` on Android).
  final String? testId;

  /// Full SwiftUI & Apple Liquid Glass options for iOS.
  final NativeButtonIosOptions? ios;

  /// Full Jetpack Compose Material 3 & Material 3 Expressive options for
  /// Android.
  final NativeButtonAndroidOptions? android;

  /// Policy controlling native rendering vs non-mobile fallback.
  final NativeRenderPolicy policy;

  /// Optional explicit fallback widget builder when native rendering is inactive.
  final NativeFallbackBuilder? fallbackBuilder;

  /// Optional structured diagnostics listener.
  final NativeDiagnosticsCallback? onDiagnostics;

  /// Eager gesture recognizers forwarded to the underlying platform view.
  final Set<Factory<OneSequenceGestureRecognizer>> gestureRecognizers;

  /// Optional bridge override for deterministic widget tests.
  final NativePlatformBridge? bridge;

  @override
  Widget build(BuildContext context) {
    return NativeButtonHost(
      label: label,
      icon: icon,
      iconPosition: iconPosition,
      onPressed: onPressed,
      variant: variant,
      enabled: enabled,
      loading: loading,
      tintColor: tintColor,
      semanticLabel: semanticLabel,
      semanticHint: semanticHint,
      testId: testId,
      ios: ios,
      android: android,
      policy: policy,
      fallbackBuilder: fallbackBuilder,
      onDiagnostics: onDiagnostics,
      gestureRecognizers: gestureRecognizers,
      bridge: bridge,
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../bridge/messages.g.dart';
import '../bridge/native_bridge.dart';
import '../bridge/wire_mapper.dart';
import '../catalog/capabilities.dart';
import '../fallback/fallback_policy.dart';
import '../tokens/native_tokens.dart';
import '../widgets/actions/native_button_options.dart';
import 'native_view_host.dart';

/// Adapts `NativeButton` properties to the shared [NativeViewHost].
class NativeButtonHost extends StatelessWidget {
  const NativeButtonHost({
    super.key,
    required this.label,
    required this.icon,
    required this.iconPosition,
    required this.onPressed,
    required this.variant,
    required this.enabled,
    required this.loading,
    required this.tintColor,
    required this.semanticLabel,
    required this.semanticHint,
    required this.testId,
    required this.ios,
    required this.android,
    required this.policy,
    required this.fallbackBuilder,
    required this.onDiagnostics,
    required this.gestureRecognizers,
    required this.bridge,
  });

  final String? label;
  final NativeIconToken? icon;
  final NativeButtonIconPosition iconPosition;
  final VoidCallback? onPressed;
  final NativeButtonVariant variant;
  final bool enabled;
  final bool loading;
  final Color? tintColor;
  final String? semanticLabel;
  final String? semanticHint;
  final String? testId;
  final NativeButtonIosOptions? ios;
  final NativeButtonAndroidOptions? android;
  final NativeRenderPolicy policy;
  final NativeFallbackBuilder? fallbackBuilder;
  final NativeDiagnosticsCallback? onDiagnostics;
  final Set<Factory<OneSequenceGestureRecognizer>> gestureRecognizers;
  final NativePlatformBridge? bridge;

  bool get _isInteractive => enabled && !loading && onPressed != null;

  bool get _fillsAvailableWidth {
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        ios?.sizing == NativeIosButtonSizing.flexible) {
      return true;
    }
    if (defaultTargetPlatform == TargetPlatform.android &&
        android?.widthSizing == NativeAndroidButtonWidth.fillMaxWidth) {
      return true;
    }
    return false;
  }

  /// Like Flutter's own buttons, an exact parent width stretches the button
  /// unless `fitted` / `wrapContent` is requested.
  bool get _stretchesToTightWidth => switch (defaultTargetPlatform) {
    TargetPlatform.iOS =>
      ios?.sizing == null || ios?.sizing == NativeIosButtonSizing.automatic,
    TargetPlatform.android => android?.widthSizing == null,
    _ => false,
  };

  Size _estimateSize(double fontScale) {
    final hasLabel = label != null && label!.isNotEmpty;
    final hasIcon = icon != null;
    final scale = fontScale.clamp(0.85, 2.5);

    double height = 44.0;
    if (defaultTargetPlatform == TargetPlatform.android) {
      height = switch (android?.size) {
        NativeAndroidButtonSize.extraSmall => 32.0,
        NativeAndroidButtonSize.small => 40.0,
        NativeAndroidButtonSize.medium => 56.0,
        NativeAndroidButtonSize.large => 96.0,
        NativeAndroidButtonSize.extraLarge => 136.0,
        null => 40.0,
      };
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      height = switch (ios?.controlSize) {
        NativeIosControlSize.mini => 26.0,
        NativeIosControlSize.small => 32.0,
        NativeIosControlSize.regular => 44.0,
        NativeIosControlSize.large => 50.0,
        NativeIosControlSize.extraLarge => 58.0,
        null => 44.0,
      };
    }

    if (!hasLabel && hasIcon) {
      final side = (height * scale).clamp(nativeMinTouchTarget, 144.0);
      return Size(side, side);
    }

    final charCount = label?.length ?? 0;
    final horizontalPadding = (height >= 56 ? 48.0 : 32.0);
    final iconWidth = hasIcon ? (20.0 + 8.0) : 0.0;
    final estimatedWidth =
        (charCount * 9.5 * scale + horizontalPadding + iconWidth).clamp(
          64.0,
          360.0,
        );
    final estimatedHeight = (height * (scale > 1.2 ? scale * 0.9 : 1.0)).clamp(
      nativeMinTouchTarget,
      200.0,
    );
    return Size(estimatedWidth, estimatedHeight);
  }

  @override
  Widget build(BuildContext context) {
    return NativeViewHost(
      componentId: NativeComponentIds.button,
      interactive: _isInteractive,
      propsSignature: <Object?>[
        label,
        icon,
        iconPosition,
        variant,
        loading,
        tintColor,
        ios,
        android,
      ],
      buildProps: (props) => WireMapper.buildButtonProps(
        label: label,
        icon: icon,
        iconPosition: iconPosition,
        variant: variant,
        loading: loading,
        tintColor: tintColor,
        stretchWidth: props.stretchWidth,
        textDirection: props.textDirection,
        iosOptions: ios,
        androidOptions: android,
      ),
      onEvent: (payload) {
        switch (payload) {
          case WirePressedEvent():
            onPressed?.call();
          default:
            break;
        }
      },
      estimateSize: _estimateSize,
      fillsAvailableWidth: _fillsAvailableWidth,
      stretchesToTightWidth: _stretchesToTightWidth,
      semanticLabel: semanticLabel,
      semanticHint: semanticHint,
      testId: testId,
      androidCompositionMode:
          android?.compositionMode ?? AndroidCompositionMode.surfaceHybrid,
      policy: policy,
      fallbackBuilder: fallbackBuilder,
      defaultFallbackBuilder: (context, estimatedSize) =>
          _DefaultSemanticsButtonFallback(
            label: label,
            semanticLabel: semanticLabel,
            semanticHint: semanticHint,
            enabled: _isInteractive,
            loading: loading,
            estimatedSize: estimatedSize,
            onPressed: onPressed,
          ),
      onDiagnostics: onDiagnostics,
      gestureRecognizers: gestureRecognizers,
      bridge: bridge,
    );
  }
}

class _DefaultSemanticsButtonFallback extends StatelessWidget {
  const _DefaultSemanticsButtonFallback({
    required this.label,
    required this.semanticLabel,
    required this.semanticHint,
    required this.enabled,
    required this.loading,
    required this.estimatedSize,
    required this.onPressed,
  });

  final String? label;
  final String? semanticLabel;
  final String? semanticHint;
  final bool enabled;
  final bool loading;
  final Size estimatedSize;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final textDirection = Directionality.maybeOf(context) ?? TextDirection.ltr;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      hint: semanticHint,
      onTap: enabled ? onPressed : null,
      child: GestureDetector(
        onTap: enabled ? onPressed : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: 48,
            minHeight: estimatedSize.height,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: enabled
                  ? const Color(0x1F007AFF)
                  : const Color(0x0F8E8E93),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                textDirection: textDirection,
                children: <Widget>[
                  if (loading)
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        end: label != null ? 8 : 0,
                      ),
                      child: Text(
                        '…',
                        textDirection: textDirection,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                  if (label != null)
                    Text(
                      label!,
                      textDirection: textDirection,
                      style: TextStyle(
                        fontSize: 15,
                        color: enabled
                            ? const Color(0xFF007AFF)
                            : const Color(0xFF8E8E93),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

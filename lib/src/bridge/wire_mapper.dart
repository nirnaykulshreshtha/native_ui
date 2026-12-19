import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../theme/native_theme.dart';
import '../tokens/native_tokens.dart';
import '../widgets/actions/native_button_options.dart';
import 'messages.g.dart';
import 'protocol_constants.dart';

/// Maps Dart button configuration and ambient Flutter theme/locale state into
/// typed Pigeon DTOs.
abstract final class WireMapper {
  /// Builds the snapshot shared by every component around its [props].
  static WireViewConfig buildViewConfig({
    required String viewId,
    required int generation,
    required int revision,
    required String actionId,
    required bool enabled,
    required int ackedEventSequence,
    required bool fillWidth,
    required bool fillHeight,
    required String? semanticLabel,
    required String? semanticHint,
    required String? testId,
    required double? maxConstraintWidth,
    required double? maxConstraintHeight,
    required TextDirection textDirection,
    required String? localeTag,
    required double fontScale,
    required NativeThemeData themeData,
    required WireComponentProps props,
  }) {
    return WireViewConfig(
      protocolMajor: kNativeUiProtocolMajor,
      protocolMinor: kNativeUiProtocolMinor,
      viewId: viewId,
      generation: generation,
      revision: revision,
      actionId: actionId,
      enabled: enabled,
      ackedEventSequence: ackedEventSequence,
      fillWidth: fillWidth,
      fillHeight: fillHeight,
      semanticLabel: semanticLabel,
      semanticHint: semanticHint,
      testId: testId,
      maxConstraintWidth: maxConstraintWidth,
      maxConstraintHeight: maxConstraintHeight,
      theme: mapTheme(themeData, textDirection, localeTag, fontScale),
      props: props,
    );
  }

  /// Builds the theme snapshot sent with every view.
  static WireThemeContext mapTheme(
    NativeThemeData themeData,
    TextDirection textDirection,
    String? localeTag,
    double fontScale,
  ) => WireThemeContext(
    brightnessOverride: switch (themeData.brightness) {
      null => WireBrightnessOverride.system,
      Brightness.light => WireBrightnessOverride.light,
      Brightness.dark => WireBrightnessOverride.dark,
    },
    accentColorArgb: themeData.accentColor?.toARGB32(),
    fontScale: fontScale,
    textDirection: textDirection == TextDirection.rtl
        ? WireTextDirection.rtl
        : WireTextDirection.ltr,
    localeTag: localeTag,
    iosGlass: WireLiquidGlassConfig(
      variant: mapGlassVariant(themeData.ios.glass.variant),
      tintArgb: themeData.ios.glass.tint?.toARGB32(),
      interactive: themeData.ios.glass.interactive,
    ),
    androidMotionScheme: _mapMotionScheme(themeData.android.motionScheme),
    androidUseDynamicColor: themeData.android.useDynamicColor,
    androidUseExpressiveTheme: themeData.android.useExpressiveTheme,
    androidSeedColorArgb: themeData.android.seedColor?.toARGB32(),
  );

  /// Builds `NativeButton` props.
  static WireButtonProps buildButtonProps({
    required String? label,
    required NativeIconToken? icon,
    required NativeButtonIconPosition iconPosition,
    required NativeButtonVariant variant,
    required bool loading,
    required Color? tintColor,
    required bool stretchWidth,
    required TextDirection textDirection,
    required NativeButtonIosOptions? iosOptions,
    required NativeButtonAndroidOptions? androidOptions,
  }) {
    var wireIosOptions = iosOptions == null
        ? null
        : _mapIosOptions(iosOptions, textDirection);
    var wireAndroidOptions = androidOptions == null
        ? null
        : _mapAndroidOptions(androidOptions, textDirection);
    if (stretchWidth) {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        wireIosOptions = (wireIosOptions ?? WireIosButtonOptions())
          ..sizing = WireIosButtonSizing.flexible;
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        wireAndroidOptions = (wireAndroidOptions ?? WireAndroidButtonOptions())
          ..widthSizing = WireAndroidButtonWidth.fillMaxWidth;
      }
    }

    return WireButtonProps(
      label: label,
      icon: icon == null ? null : mapIcon(icon),
      iconPosition: switch (iconPosition) {
        NativeButtonIconPosition.leading => WireButtonIconPosition.leading,
        NativeButtonIconPosition.trailing => WireButtonIconPosition.trailing,
      },
      variant: switch (variant) {
        NativeButtonVariant.automatic => WireButtonVariant.automatic,
        NativeButtonVariant.filled => WireButtonVariant.filled,
        NativeButtonVariant.tonal => WireButtonVariant.tonal,
        NativeButtonVariant.elevated => WireButtonVariant.elevated,
        NativeButtonVariant.outlined => WireButtonVariant.outlined,
        NativeButtonVariant.text => WireButtonVariant.text,
        NativeButtonVariant.glass => WireButtonVariant.glass,
        NativeButtonVariant.glassProminent => WireButtonVariant.glassProminent,
      },
      loading: loading,
      tintColorArgb: tintColor?.toARGB32(),
      iosOptions: wireIosOptions,
      androidOptions: wireAndroidOptions,
    );
  }

  static WireIconToken mapIcon(NativeIconToken icon) =>
      WireIconToken.values.byName(icon.name);

  static WireFontWeight mapFontWeight(NativeFontWeight weight) {
    return switch (weight) {
      NativeFontWeight.ultraLight => WireFontWeight.ultraLight,
      NativeFontWeight.thin => WireFontWeight.thin,
      NativeFontWeight.light => WireFontWeight.light,
      NativeFontWeight.regular => WireFontWeight.regular,
      NativeFontWeight.medium => WireFontWeight.medium,
      NativeFontWeight.semibold => WireFontWeight.semibold,
      NativeFontWeight.bold => WireFontWeight.bold,
      NativeFontWeight.heavy => WireFontWeight.heavy,
      NativeFontWeight.black => WireFontWeight.black,
    };
  }

  static WireLiquidGlassVariant mapGlassVariant(
    NativeLiquidGlassVariant variant,
  ) {
    return switch (variant) {
      NativeLiquidGlassVariant.regular => WireLiquidGlassVariant.regular,
      NativeLiquidGlassVariant.clear => WireLiquidGlassVariant.clear,
      NativeLiquidGlassVariant.identity => WireLiquidGlassVariant.identity,
    };
  }

  static WireAndroidMotionScheme _mapMotionScheme(
    NativeAndroidMotionScheme scheme,
  ) {
    return switch (scheme) {
      NativeAndroidMotionScheme.expressive =>
        WireAndroidMotionScheme.expressive,
      NativeAndroidMotionScheme.standard => WireAndroidMotionScheme.standard,
    };
  }

  static WireEdgeInsets _mapInsets(
    EdgeInsetsGeometry insets,
    TextDirection direction,
  ) {
    final resolved = insets.resolve(direction);
    final start = direction == TextDirection.rtl
        ? resolved.right
        : resolved.left;
    final end = direction == TextDirection.rtl ? resolved.left : resolved.right;
    return WireEdgeInsets(
      start: start,
      top: resolved.top,
      end: end,
      bottom: resolved.bottom,
    );
  }

  static WireIosButtonOptions _mapIosOptions(
    NativeButtonIosOptions opts,
    TextDirection direction,
  ) {
    return WireIosButtonOptions(
      style: switch (opts.style) {
        null => null,
        NativeIosButtonStyle.automatic => WireIosButtonStyle.automatic,
        NativeIosButtonStyle.plain => WireIosButtonStyle.plain,
        NativeIosButtonStyle.borderless => WireIosButtonStyle.borderless,
        NativeIosButtonStyle.bordered => WireIosButtonStyle.bordered,
        NativeIosButtonStyle.borderedProminent =>
          WireIosButtonStyle.borderedProminent,
        NativeIosButtonStyle.glass => WireIosButtonStyle.glass,
        NativeIosButtonStyle.glassProminent =>
          WireIosButtonStyle.glassProminent,
        NativeIosButtonStyle.customGlass => WireIosButtonStyle.customGlass,
      },
      glass: opts.glass == null
          ? null
          : WireLiquidGlassConfig(
              variant: mapGlassVariant(opts.glass!.variant),
              tintArgb: opts.glass!.tint?.toARGB32(),
              interactive: opts.glass!.interactive,
            ),
      role: switch (opts.role) {
        null => null,
        NativeIosButtonRole.standard => WireIosButtonRole.standard,
        NativeIosButtonRole.destructive => WireIosButtonRole.destructive,
        NativeIosButtonRole.cancel => WireIosButtonRole.cancel,
        NativeIosButtonRole.confirm => WireIosButtonRole.confirm,
        NativeIosButtonRole.close => WireIosButtonRole.close,
      },
      borderShape: switch (opts.borderShape) {
        null => null,
        NativeIosButtonBorderShape.automatic =>
          WireIosButtonBorderShape.automatic,
        NativeIosButtonBorderShape.capsule => WireIosButtonBorderShape.capsule,
        NativeIosButtonBorderShape.circle => WireIosButtonBorderShape.circle,
        NativeIosButtonBorderShape.roundedRectangle =>
          WireIosButtonBorderShape.roundedRectangle,
      },
      cornerRadius: opts.cornerRadius,
      controlSize: switch (opts.controlSize) {
        null => null,
        NativeIosControlSize.mini => WireIosControlSize.mini,
        NativeIosControlSize.small => WireIosControlSize.small,
        NativeIosControlSize.regular => WireIosControlSize.regular,
        NativeIosControlSize.large => WireIosControlSize.large,
        NativeIosControlSize.extraLarge => WireIosControlSize.extraLarge,
      },
      sizing: switch (opts.sizing) {
        null => null,
        NativeIosButtonSizing.automatic => WireIosButtonSizing.automatic,
        NativeIosButtonSizing.fitted => WireIosButtonSizing.fitted,
        NativeIosButtonSizing.flexible => WireIosButtonSizing.flexible,
      },
      repeatBehavior: switch (opts.repeatBehavior) {
        null => null,
        NativeIosButtonRepeatBehavior.automatic =>
          WireIosButtonRepeatBehavior.automatic,
        NativeIosButtonRepeatBehavior.enabled =>
          WireIosButtonRepeatBehavior.enabled,
        NativeIosButtonRepeatBehavior.disabled =>
          WireIosButtonRepeatBehavior.disabled,
      },
      tintArgb: opts.tint?.toARGB32(),
      foregroundColorArgb: opts.foregroundColor?.toARGB32(),
      fontSize: opts.fontSize,
      fontWeight: opts.fontWeight == null
          ? null
          : mapFontWeight(opts.fontWeight!),
      maxLines: opts.maxLines,
      symbolRenderingMode: switch (opts.symbolRenderingMode) {
        null => null,
        NativeSfSymbolRenderingMode.monochrome =>
          WireSfSymbolRenderingMode.monochrome,
        NativeSfSymbolRenderingMode.hierarchical =>
          WireSfSymbolRenderingMode.hierarchical,
        NativeSfSymbolRenderingMode.palette =>
          WireSfSymbolRenderingMode.palette,
        NativeSfSymbolRenderingMode.multicolor =>
          WireSfSymbolRenderingMode.multicolor,
      },
      iconSize: opts.iconSize,
      contentPadding: opts.contentPadding == null
          ? null
          : _mapInsets(opts.contentPadding!, direction),
      disableAnimations: opts.disableAnimations,
    );
  }

  static WireAndroidButtonShape _mapAndroidShape(NativeAndroidButtonShape s) {
    return switch (s) {
      NativeAndroidButtonShape.automatic => WireAndroidButtonShape.automatic,
      NativeAndroidButtonShape.none => WireAndroidButtonShape.none,
      NativeAndroidButtonShape.pill => WireAndroidButtonShape.pill,
      NativeAndroidButtonShape.square => WireAndroidButtonShape.square,
      NativeAndroidButtonShape.rounded => WireAndroidButtonShape.rounded,
      NativeAndroidButtonShape.cut => WireAndroidButtonShape.cut,
    };
  }

  static WireAndroidButtonOptions _mapAndroidOptions(
    NativeButtonAndroidOptions opts,
    TextDirection direction,
  ) {
    return WireAndroidButtonOptions(
      style: switch (opts.style) {
        null => null,
        NativeAndroidButtonStyle.filled => WireAndroidButtonStyle.filled,
        NativeAndroidButtonStyle.tonal => WireAndroidButtonStyle.tonal,
        NativeAndroidButtonStyle.elevated => WireAndroidButtonStyle.elevated,
        NativeAndroidButtonStyle.outlined => WireAndroidButtonStyle.outlined,
        NativeAndroidButtonStyle.text => WireAndroidButtonStyle.text,
      },
      size: switch (opts.size) {
        null => null,
        NativeAndroidButtonSize.extraSmall => WireAndroidButtonSize.extraSmall,
        NativeAndroidButtonSize.small => WireAndroidButtonSize.small,
        NativeAndroidButtonSize.medium => WireAndroidButtonSize.medium,
        NativeAndroidButtonSize.large => WireAndroidButtonSize.large,
        NativeAndroidButtonSize.extraLarge => WireAndroidButtonSize.extraLarge,
      },
      shape: opts.shape == null ? null : _mapAndroidShape(opts.shape!),
      cornerRadius: opts.cornerRadius,
      pressedShape: opts.pressedShape == null
          ? null
          : _mapAndroidShape(opts.pressedShape!),
      pressedCornerRadius: opts.pressedCornerRadius,
      motionScheme: opts.motionScheme == null
          ? null
          : _mapMotionScheme(opts.motionScheme!),
      colors: opts.colors == null
          ? null
          : WireAndroidButtonColors(
              containerColorArgb: opts.colors!.containerColor?.toARGB32(),
              contentColorArgb: opts.colors!.contentColor?.toARGB32(),
              disabledContainerColorArgb: opts.colors!.disabledContainerColor
                  ?.toARGB32(),
              disabledContentColorArgb: opts.colors!.disabledContentColor
                  ?.toARGB32(),
            ),
      elevation: opts.elevation == null
          ? null
          : WireAndroidButtonElevation(
              defaultElevation: opts.elevation!.defaultElevation,
              pressedElevation: opts.elevation!.pressedElevation,
              focusedElevation: opts.elevation!.focusedElevation,
              hoveredElevation: opts.elevation!.hoveredElevation,
              disabledElevation: opts.elevation!.disabledElevation,
            ),
      border: opts.border == null
          ? null
          : WireAndroidBorderStroke(
              width: opts.border!.width,
              colorArgb: opts.border!.color.toARGB32(),
            ),
      contentPadding: opts.contentPadding == null
          ? null
          : _mapInsets(opts.contentPadding!, direction),
      widthSizing: switch (opts.widthSizing) {
        null => null,
        NativeAndroidButtonWidth.wrapContent =>
          WireAndroidButtonWidth.wrapContent,
        NativeAndroidButtonWidth.fillMaxWidth =>
          WireAndroidButtonWidth.fillMaxWidth,
      },
      iconSize: opts.iconSize,
      iconSpacing: opts.iconSpacing,
      fontSize: opts.fontSize,
      fontWeight: opts.fontWeight == null
          ? null
          : mapFontWeight(opts.fontWeight!),
      maxLines: opts.maxLines,
      softWrap: opts.softWrap,
      useDynamicColor: opts.useDynamicColor,
    );
  }
}

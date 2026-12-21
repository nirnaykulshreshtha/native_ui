import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit/src/bridge/messages.g.dart';
import 'package:native_ui_kit/testing.dart';

Widget _wrapTestApp(
  Widget child, {
  FakeNativeBridge? bridge,
  NativeThemeData themeData = const NativeThemeData(),
  TextDirection textDirection = TextDirection.ltr,
  double textScale = 1.0,
  Locale locale = const Locale('en', 'US'),
}) {
  Widget tree = Localizations(
    locale: locale,
    delegates: const <LocalizationsDelegate<dynamic>>[
      DefaultWidgetsLocalizations.delegate,
    ],
    child: Directionality(
      textDirection: textDirection,
      child: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: NativeTheme(data: themeData, child: child),
      ),
    ),
  );
  if (bridge != null) {
    tree = NativeBridgeScope(bridge: bridge, child: tree);
  }
  return tree;
}

void main() {
  group('NativeButton intrinsic sizing & layout participation', () {
    testWidgets(
      'works seamlessly inside Row, Column, Wrap, Center, and SizedBox',
      (tester) async {
        final bridge = FakeNativeBridge();
        await tester.pumpWidget(
          _wrapTestApp(
            bridge: bridge,
            Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    NativeButton(label: 'Row A', onPressed: () {}),
                    NativeButton(
                      icon: NativeIconToken.add,
                      semanticLabel: 'Add',
                      onPressed: () {},
                    ),
                  ],
                ),
                Wrap(
                  children: <Widget>[
                    NativeButton(label: 'Wrap Chip', onPressed: () {}),
                  ],
                ),
                Center(
                  child: NativeButton(label: 'Centered', onPressed: () {}),
                ),
                SizedBox(
                  width: 220,
                  height: 52,
                  child: NativeButton(label: 'Bounded', onPressed: () {}),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(bridge.allViews.length, 5);

        final bounded = bridge.allViews.firstWhere(
          (v) => v.button.label == 'Bounded',
        );
        expect(bounded.lastMaxWidth, 220.0);
        expect(bounded.lastMaxHeight, 52.0);
      },
    );

    testWidgets(
      'updates RenderBox layout when native reports measured size changes >= 0.5px',
      (tester) async {
        final bridge = FakeNativeBridge(autoReportIntrinsicSize: false);
        await tester.pumpWidget(
          _wrapTestApp(
            bridge: bridge,
            Center(
              child: NativeButton(
                key: const ValueKey<String>('sized_btn'),
                label: 'Resize Me',
                onPressed: () {},
              ),
            ),
          ),
        );
        await tester.pump();

        final viewId = bridge.activeViewIds.single;
        final initialSize = tester.getSize(
          find.byKey(const ValueKey<String>('sized_btn')),
        );
        expect(initialSize.width, greaterThan(0));
        expect(initialSize.height, greaterThan(0));

        bridge.simulateMeasuredSize(viewId, const Size(184.0, 56.0));
        await tester.pump();

        expect(
          tester.getSize(find.byKey(const ValueKey<String>('sized_btn'))),
          const Size(184.0, 56.0),
        );

        // Sub-threshold change (< 0.5px) is filtered cleanly without relayout churn.
        bridge.simulateMeasuredSize(viewId, const Size(184.2, 56.3));
        await tester.pump();
        expect(
          tester.getSize(find.byKey(const ValueKey<String>('sized_btn'))),
          const Size(184.0, 56.0),
        );
      },
    );

    testWidgets(
      'expands horizontally when Android widthSizing == fillMaxWidth or iOS sizing == flexible',
      (tester) async {
        final bridge = FakeNativeBridge();

        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);

        await tester.pumpWidget(
          _wrapTestApp(
            bridge: bridge,
            Center(
              child: SizedBox(
                width: 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    NativeButton(
                      key: const ValueKey<String>('fill_android'),
                      label: 'Full Width Android',
                      android: const NativeButtonAndroidOptions(
                        widthSizing: NativeAndroidButtonWidth.fillMaxWidth,
                      ),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(
          tester
              .getSize(find.byKey(const ValueKey<String>('fill_android')))
              .width,
          300.0,
        );

        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        await tester.pumpWidget(
          _wrapTestApp(
            bridge: bridge,
            Center(
              child: SizedBox(
                width: 280,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    NativeButton(
                      key: const ValueKey<String>('fill_ios'),
                      label: 'Flexible iOS',
                      ios: const NativeButtonIosOptions(
                        sizing: NativeIosButtonSizing.flexible,
                      ),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(
          tester.getSize(find.byKey(const ValueKey<String>('fill_ios'))).width,
          280.0,
        );
      },
    );
  });

  group('NativeButton tight width, dry layout & touch targets', () {
    Widget button({
      NativeButtonIosOptions? ios,
      NativeButtonAndroidOptions? android,
    }) =>
        NativeButton(label: 'Go', ios: ios, android: android, onPressed: () {});

    testWidgets('supports dry layout and matches the real layout size', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapTestApp(bridge: FakeNativeBridge(), Center(child: button())),
      );
      await tester.pump();
      await tester.pump();

      final box = tester.renderObject<RenderBox>(find.byType(NativeButton));
      expect(box.getDryLayout(const BoxConstraints(maxWidth: 300)), box.size);
      expect(
        box.getDryLayout(const BoxConstraints.tightFor(width: 220)).width,
        220,
      );
      expect(
        box.getDryBaseline(const BoxConstraints(), TextBaseline.alphabetic),
        isNull,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'stretches the native button only while the parent width is tight',
      (tester) async {
        final bridge = FakeNativeBridge();
        final isIos = defaultTargetPlatform == TargetPlatform.iOS;
        bool stretched() {
          final config = bridge.allViews.single.button;
          return isIos
              ? config.iosOptions?.sizing == WireIosButtonSizing.flexible
              : config.androidOptions?.widthSizing ==
                    WireAndroidButtonWidth.fillMaxWidth;
        }

        Future<void> pumpWidth(double? width) async {
          await tester.pumpWidget(
            _wrapTestApp(
              bridge: bridge,
              Center(
                child: SizedBox(width: width, child: button()),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();
        }

        await pumpWidth(null);
        expect(stretched(), isFalse);
        await pumpWidth(240);
        expect(stretched(), isTrue);
        final revision = bridge.allViews.single.config.revision;
        await pumpWidth(240);
        expect(bridge.allViews.single.config.revision, revision);
        await pumpWidth(null);
        expect(stretched(), isFalse);
      },
      variant: const TargetPlatformVariant(<TargetPlatform>{
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets(
      'explicit fitted / wrapContent keeps natural width in a tight parent',
      (tester) async {
        final bridge = FakeNativeBridge();
        await tester.pumpWidget(
          _wrapTestApp(
            bridge: bridge,
            Center(
              child: SizedBox(
                width: 240,
                child: button(
                  ios: const NativeButtonIosOptions(
                    sizing: NativeIosButtonSizing.fitted,
                  ),
                  android: const NativeButtonAndroidOptions(
                    widthSizing: NativeAndroidButtonWidth.wrapContent,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        final config = bridge.allViews.single.button;
        expect(config.iosOptions?.sizing, WireIosButtonSizing.fitted);
        expect(
          config.androidOptions?.widthSizing,
          WireAndroidButtonWidth.wrapContent,
        );
      },
      variant: const TargetPlatformVariant(<TargetPlatform>{
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets(
      'initial estimate meets the platform minimum touch target',
      (tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            bridge: FakeNativeBridge(autoReportIntrinsicSize: false),
            Center(
              child: button(
                ios: const NativeButtonIosOptions(
                  controlSize: NativeIosControlSize.mini,
                ),
                android: const NativeButtonAndroidOptions(
                  size: NativeAndroidButtonSize.extraSmall,
                ),
              ),
            ),
          ),
        );
        expect(
          tester.getSize(find.byType(NativeButton)).height,
          defaultTargetPlatform == TargetPlatform.android ? 48 : 44,
        );
      },
      variant: const TargetPlatformVariant(<TargetPlatform>{
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  });

  group('NativeButton full property serialization', () {
    testWidgets(
      'serializes complete iOS SwiftUI + Liquid Glass properties & theme',
      (tester) async {
        final bridge = FakeNativeBridge();
        const theme = NativeThemeData(
          brightness: Brightness.dark,
          accentColor: Color(0xFF007AFF),
          ios: NativeIosThemeData(
            glass: LiquidGlassThemeData(
              variant: NativeLiquidGlassVariant.regular,
              tint: Color(0xFF34C759),
              interactive: true,
            ),
          ),
        );

        await tester.pumpWidget(
          _wrapTestApp(
            bridge: bridge,
            themeData: theme,
            textDirection: TextDirection.rtl,
            textScale: 1.35,
            locale: const Locale('ar', 'EG'),
            NativeButton(
              label: 'Confirm Glass',
              icon: NativeIconToken.check,
              iconPosition: NativeButtonIconPosition.trailing,
              variant: NativeButtonVariant.filled,
              tintColor: const Color(0xFFFF3B30),
              semanticLabel: 'Confirm action',
              semanticHint: 'Double tap to confirm',
              testId: 'confirm_glass_btn',
              ios: const NativeButtonIosOptions(
                style: NativeIosButtonStyle.customGlass,
                glass: NativeLiquidGlassOptions(
                  variant: NativeLiquidGlassVariant.clear,
                  tint: Color(0xFF5856D6),
                  interactive: true,
                ),
                role: NativeIosButtonRole.confirm,
                borderShape: NativeIosButtonBorderShape.roundedRectangle,
                cornerRadius: 18.0,
                controlSize: NativeIosControlSize.extraLarge,
                sizing: NativeIosButtonSizing.fitted,
                repeatBehavior: NativeIosButtonRepeatBehavior.enabled,
                tint: Color(0xFFAF52DE),
                foregroundColor: Color(0xFFFFFFFF),
                fontSize: 17.0,
                fontWeight: NativeFontWeight.semibold,
                maxLines: 2,
                symbolRenderingMode: NativeSfSymbolRenderingMode.hierarchical,
                iconSize: 20.0,
                contentPadding: EdgeInsetsDirectional.fromSTEB(18, 12, 14, 12),
                disableAnimations: true,
              ),
              onPressed: () {},
            ),
          ),
        );
        await tester.pump();

        final recorded = bridge.allViews.single;
        final cfg = recorded.config;
        final button = cfg.props as WireButtonProps;
        expect(cfg.protocolMajor, kNativeUiProtocolMajor);
        expect(cfg.protocolMinor, kNativeUiProtocolMinor);
        expect(button.label, 'Confirm Glass');
        expect(button.icon, WireIconToken.check);
        expect(button.iconPosition, WireButtonIconPosition.trailing);
        expect(button.variant, WireButtonVariant.filled);
        expect(button.tintColorArgb, const Color(0xFFFF3B30).toARGB32());
        expect(cfg.semanticLabel, 'Confirm action');
        expect(cfg.semanticHint, 'Double tap to confirm');
        expect(cfg.testId, 'confirm_glass_btn');

        expect(cfg.theme.brightnessOverride, WireBrightnessOverride.dark);
        expect(cfg.theme.textDirection, WireTextDirection.rtl);
        expect(cfg.theme.localeTag, 'ar-EG');
        expect(cfg.theme.fontScale, closeTo(1.35, 0.001));
        expect(cfg.theme.iosGlass!.variant, WireLiquidGlassVariant.regular);

        final ios = button.iosOptions!;
        expect(ios.style, WireIosButtonStyle.customGlass);
        expect(ios.glass!.variant, WireLiquidGlassVariant.clear);
        expect(ios.glass!.tintArgb, const Color(0xFF5856D6).toARGB32());
        expect(ios.glass!.interactive, isTrue);
        expect(ios.role, WireIosButtonRole.confirm);
        expect(ios.borderShape, WireIosButtonBorderShape.roundedRectangle);
        expect(ios.cornerRadius, 18.0);
        expect(ios.controlSize, WireIosControlSize.extraLarge);
        expect(ios.sizing, WireIosButtonSizing.fitted);
        expect(ios.repeatBehavior, WireIosButtonRepeatBehavior.enabled);
        expect(ios.tintArgb, const Color(0xFFAF52DE).toARGB32());
        expect(ios.foregroundColorArgb, const Color(0xFFFFFFFF).toARGB32());
        expect(ios.fontSize, 17.0);
        expect(ios.fontWeight, WireFontWeight.semibold);
        expect(ios.maxLines, 2);
        expect(ios.symbolRenderingMode, WireSfSymbolRenderingMode.hierarchical);
        expect(ios.iconSize, 20.0);
        expect(ios.contentPadding!.start, 18.0);
        expect(ios.contentPadding!.end, 14.0);
        expect(ios.disableAnimations, isTrue);
      },
    );

    testWidgets(
      'serializes complete Android Compose Material 3 & Expressive options',
      (tester) async {
        final bridge = FakeNativeBridge();
        const theme = NativeThemeData(
          android: NativeAndroidThemeData(
            motionScheme: NativeAndroidMotionScheme.expressive,
            useDynamicColor: false,
            useExpressiveTheme: true,
            seedColor: Color(0xFF6750A4),
          ),
        );

        await tester.pumpWidget(
          _wrapTestApp(
            bridge: bridge,
            themeData: theme,
            NativeButton(
              label: 'Expressive Pill',
              icon: NativeIconToken.star,
              variant: NativeButtonVariant.tonal,
              android: const NativeButtonAndroidOptions(
                style: NativeAndroidButtonStyle.elevated,
                size: NativeAndroidButtonSize.large,
                shape: NativeAndroidButtonShape.rounded,
                cornerRadius: 24.0,
                pressedShape: NativeAndroidButtonShape.cut,
                pressedCornerRadius: 10.0,
                motionScheme: NativeAndroidMotionScheme.standard,
                colors: NativeAndroidButtonColors(
                  containerColor: Color(0xFF112233),
                  contentColor: Color(0xFFFFFFFF),
                  disabledContainerColor: Color(0xFF444444),
                  disabledContentColor: Color(0xFF999999),
                ),
                elevation: NativeAndroidButtonElevation(
                  defaultElevation: 4.0,
                  pressedElevation: 8.0,
                  focusedElevation: 6.0,
                  hoveredElevation: 5.0,
                  disabledElevation: 0.0,
                ),
                border: NativeAndroidBorderStroke(
                  width: 2.0,
                  color: Color(0xFFFF9500),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
                widthSizing: NativeAndroidButtonWidth.wrapContent,
                iconSize: 28.0,
                iconSpacing: 12.0,
                fontSize: 20.0,
                fontWeight: NativeFontWeight.bold,
                maxLines: 2,
                softWrap: true,
                useDynamicColor: false,
                compositionMode: AndroidCompositionMode.expensiveHybrid,
              ),
              onPressed: () {},
            ),
          ),
        );
        await tester.pump();

        final cfg = bridge.allViews.single.config;
        final button = bridge.allViews.single.button;
        expect(
          cfg.theme.androidMotionScheme,
          WireAndroidMotionScheme.expressive,
        );
        expect(cfg.theme.androidUseDynamicColor, isFalse);
        expect(cfg.theme.androidUseExpressiveTheme, isTrue);
        expect(
          cfg.theme.androidSeedColorArgb,
          const Color(0xFF6750A4).toARGB32(),
        );

        final android = button.androidOptions!;
        expect(android.style, WireAndroidButtonStyle.elevated);
        expect(android.size, WireAndroidButtonSize.large);
        expect(android.shape, WireAndroidButtonShape.rounded);
        expect(android.cornerRadius, 24.0);
        expect(android.pressedShape, WireAndroidButtonShape.cut);
        expect(android.pressedCornerRadius, 10.0);
        expect(android.motionScheme, WireAndroidMotionScheme.standard);
        expect(
          android.colors!.containerColorArgb,
          const Color(0xFF112233).toARGB32(),
        );
        expect(
          android.colors!.disabledContentColorArgb,
          const Color(0xFF999999).toARGB32(),
        );
        expect(android.elevation!.defaultElevation, 4.0);
        expect(android.elevation!.pressedElevation, 8.0);
        expect(android.border!.width, 2.0);
        expect(android.border!.colorArgb, const Color(0xFFFF9500).toARGB32());
        expect(android.contentPadding!.start, 28.0);
        expect(android.contentPadding!.top, 14.0);
        expect(android.widthSizing, WireAndroidButtonWidth.wrapContent);
        expect(android.iconSize, 28.0);
        expect(android.iconSpacing, 12.0);
        expect(android.fontSize, 20.0);
        expect(android.fontWeight, WireFontWeight.bold);
        expect(android.maxLines, 2);
        expect(android.softWrap, isTrue);
        expect(android.useDynamicColor, isFalse);
      },
    );
  });

  group('NativeButton events, revisions, stale guards & disposal', () {
    testWidgets(
      'skips redundant syncs when props unchanged and increments revision cleanly on change',
      (tester) async {
        final bridge = FakeNativeBridge();
        var count = 0;

        Widget buildButton(String label) => _wrapTestApp(
          bridge: bridge,
          NativeButton(label: label, onPressed: () => count += 1),
        );

        await tester.pumpWidget(buildButton('First'));
        await tester.pump();

        final viewId = bridge.activeViewIds.single;
        final rev1 = bridge.viewFor(viewId)!.config.revision;
        expect(rev1, 1);

        // Rebuild with identical properties -> revision stays 1.
        await tester.pumpWidget(buildButton('First'));
        await tester.pump();
        expect(bridge.viewFor(viewId)!.config.revision, 1);

        // Update label -> config revision increases strictly.
        await tester.pumpWidget(buildButton('Second'));
        await tester.pump();
        expect(bridge.viewFor(viewId)!.config.revision, greaterThan(rev1));

        bridge.simulateTap(viewId);
        expect(count, 1);
      },
    );

    testWidgets(
      'ignores stale generation, duplicate event sequence, mismatched actionId, and loading/disabled taps',
      (tester) async {
        final bridge = FakeNativeBridge();
        final diagnostics = <NativeDiagnostic>[];
        var tapCount = 0;

        Widget buildButton({required bool enabled, required bool loading}) {
          return _wrapTestApp(
            bridge: bridge,
            NativeButton(
              label: 'Guarded',
              enabled: enabled,
              loading: loading,
              onDiagnostics: diagnostics.add,
              onPressed: () => tapCount += 1,
            ),
          );
        }

        await tester.pumpWidget(buildButton(enabled: true, loading: false));
        await tester.pump();

        final viewId = bridge.activeViewIds.single;

        // Valid tap works.
        bridge.simulateTap(viewId);
        expect(tapCount, 1);

        // Wrong generation ignored + diagnostic emitted.
        bridge.simulateTap(viewId, generationOverride: 99);
        expect(tapCount, 1);

        // Duplicate sequence ignored.
        bridge.simulateTap(viewId, eventSequenceOverride: 1);
        expect(tapCount, 1);

        // Wrong actionId ignored.
        bridge.simulateTap(viewId, actionIdOverride: 'wrong_action');
        expect(tapCount, 1);
        expect(
          diagnostics.where(
            (d) => d.code == NativeDiagnosticCode.staleViewOrEvent,
          ),
          hasLength(3),
        );

        // Loading disables tap invocation.
        await tester.pumpWidget(buildButton(enabled: true, loading: true));
        await tester.pump();
        bridge.simulateTap(viewId);
        expect(tapCount, 1);

        // Disabled blocks tap invocation.
        await tester.pumpWidget(buildButton(enabled: false, loading: false));
        await tester.pump();
        bridge.simulateTap(viewId);
        expect(tapCount, 1);
      },
    );

    testWidgets('keeps a tap that was in flight while Dart rebuilt', (
      tester,
    ) async {
      final bridge = FakeNativeBridge();
      final taps = <String>[];
      Widget build(String label, {bool enabled = true}) => _wrapTestApp(
        bridge: bridge,
        NativeButton(
          label: label,
          enabled: enabled,
          onPressed: () => taps.add(label),
        ),
      );

      await tester.pumpWidget(build('One'));
      await tester.pump();
      final viewId = bridge.activeViewIds.single;
      final inFlightId = bridge.viewFor(viewId)!.config.actionId;

      await tester.pumpWidget(build('Two'));
      await tester.pump();
      bridge.simulateTap(viewId, actionIdOverride: inFlightId);
      expect(taps, <String>['Two']);

      // Disabling and re-enabling retires the old ID.
      await tester.pumpWidget(build('Two', enabled: false));
      await tester.pump();
      await tester.pumpWidget(build('Two'));
      await tester.pump();
      bridge.simulateTap(viewId, actionIdOverride: inFlightId);
      expect(taps, <String>['Two']);
    });

    testWidgets('disposes native view when removed from widget tree', (
      tester,
    ) async {
      final bridge = FakeNativeBridge();
      await tester.pumpWidget(
        _wrapTestApp(
          bridge: bridge,
          NativeButton(label: 'Ephemeral', onPressed: () {}),
        ),
      );
      await tester.pump();

      final viewId = bridge.activeViewIds.single;
      await tester.pumpWidget(_wrapTestApp(bridge: bridge, const SizedBox()));
      await tester.pump();

      expect(bridge.activeViewIds, isEmpty);
      expect(bridge.disposedViewIds, contains(viewId));
    });
  });

  group('NativeButton policies & fallback semantics', () {
    testWidgets(
      'nativePreferred falls back cleanly on headless test without bridge',
      (tester) async {
        final diagnostics = <NativeDiagnostic>[];
        var tapped = false;

        await tester.pumpWidget(
          _wrapTestApp(
            NativeButton(
              label: 'Fallback Label',
              semanticHint: 'Activate fallback',
              onDiagnostics: diagnostics.add,
              onPressed: () => tapped = true,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Fallback Label'), findsOneWidget);
        await tester.tap(find.text('Fallback Label'));
        expect(tapped, isTrue);
        expect(
          diagnostics.any(
            (d) => d.code == NativeDiagnosticCode.unsupportedPlatform,
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'nativeOnly renders diagnostic error when backend is unavailable',
      (tester) async {
        await tester.pumpWidget(
          _wrapTestApp(
            NativeButton(
              label: 'Strict Native',
              policy: NativeRenderPolicy.nativeOnly,
              onPressed: () {},
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byKey(const ValueKey<String>('native_ui_kit_error')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'fallbackOnly invokes custom fallbackBuilder with policyFallbackOnly',
      (tester) async {
        final bridge = FakeNativeBridge();
        NativeFallbackReason? capturedReason;

        await tester.pumpWidget(
          _wrapTestApp(
            bridge: bridge,
            NativeButton(
              label: 'Bypass',
              policy: NativeRenderPolicy.fallbackOnly,
              fallbackBuilder: (context, info) {
                capturedReason = info.reason;
                return const Text('Custom Fallback Widget');
              },
              onPressed: () {},
            ),
          ),
        );
        await tester.pump();

        expect(capturedReason, NativeFallbackReason.policyFallbackOnly);
        expect(find.text('Custom Fallback Widget'), findsOneWidget);
        expect(bridge.allViews, isEmpty);
      },
    );

    testWidgets(
      'renderer rejection triggers fallbackBuilder and reports diagnostic',
      (tester) async {
        final bridge = FakeNativeBridge()
          ..nextApplyOverride = WireApplyResult(
            accepted: false,
            errorCode: WireDiagnosticCode.invalidPayload,
            errorMessage: 'Rejected by test hook',
          );
        NativeFallbackReason? capturedReason;

        await tester.pumpWidget(
          _wrapTestApp(
            bridge: bridge,
            NativeButton(
              label: 'Rejected',
              fallbackBuilder: (context, info) {
                capturedReason = info.reason;
                return const Text('Rejected Fallback');
              },
              onPressed: () {},
            ),
          ),
        );
        await tester.pump();

        expect(capturedReason, NativeFallbackReason.rendererFailure);
        expect(find.text('Rejected Fallback'), findsOneWidget);
      },
    );
  });
}

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit/testing.dart';

void main() {
  group('NativeUiCapabilities & Theme', () {
    test('NativeUiCapabilities.query returns bridge capabilities', () async {
      final bridge = FakeNativeBridge(
        capabilities: const NativeCapabilities(
          backend: NativeBackendKind.swiftui,
          backendVersion: 'swiftui-ios15+',
          osVersion: 'iOS 26.1',
          engineId: 7,
          protocolMajor: kNativeUiProtocolMajor,
          protocolMinor: 0,
          supportedComponents: <String>{NativeComponentIds.button},
          supportedFeatures: <String>{
            NativeFeatureFlags.liquidGlass,
            NativeFeatureFlags.liquidGlassStyleInit,
          },
        ),
      );

      final caps = await NativeUiCapabilities.query(bridge: bridge);
      expect(caps.backend, NativeBackendKind.swiftui);
      expect(caps.hasNativeRenderer, isTrue);
      expect(caps.supportsLiquidGlass, isTrue);
      expect(caps.supportsLiquidGlassStyleInit, isTrue);
      expect(caps.supportsMaterial3Expressive, isFalse);
      expect(caps.supportsComponent(NativeComponentIds.button), isTrue);
      expect(caps.isCompatibleWithProtocol(kNativeUiProtocolMajor), isTrue);
    });

    testWidgets('NativeTheme propagates InheritedWidget updates cleanly', (
      tester,
    ) async {
      late NativeThemeData captured;

      Widget buildApp(NativeThemeData themeData) {
        return NativeTheme(
          data: themeData,
          child: Builder(
            builder: (context) {
              captured = NativeTheme.of(context);
              return const SizedBox.shrink();
            },
          ),
        );
      }

      const initialTheme = NativeThemeData(
        brightness: Brightness.light,
        accentColor: Color(0xFF0066FF),
        ios: NativeIosThemeData(
          glass: LiquidGlassThemeData(
            variant: NativeLiquidGlassVariant.clear,
            tint: Color(0xFF3399FF),
            interactive: false,
          ),
        ),
        android: NativeAndroidThemeData(
          motionScheme: NativeAndroidMotionScheme.expressive,
          useDynamicColor: false,
          useExpressiveTheme: true,
          seedColor: Color(0xFF6750A4),
        ),
      );

      await tester.pumpWidget(buildApp(initialTheme));
      expect(captured, initialTheme);
      expect(captured.ios.glass.variant, NativeLiquidGlassVariant.clear);
      expect(
        captured.android.motionScheme,
        NativeAndroidMotionScheme.expressive,
      );

      const updatedTheme = NativeThemeData(
        brightness: Brightness.dark,
        accentColor: Color(0xFF00AA88),
      );
      await tester.pumpWidget(buildApp(updatedTheme));
      expect(captured.brightness, Brightness.dark);
      expect(captured.accentColor, const Color(0xFF00AA88));
    });
  });
}

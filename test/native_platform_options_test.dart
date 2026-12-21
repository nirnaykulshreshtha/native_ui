import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit/src/bridge/messages.g.dart';
import 'package:native_ui_kit/testing.dart';

/// What reaches the native side for [child].
Future<T> _props<T extends WireComponentProps>(
  WidgetTester tester,
  Widget child,
) async {
  final bridge = FakeNativeBridge();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: NativeBridgeScope(bridge: bridge, child: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return bridge.allViews.map((v) => v.config.props).whereType<T>().last;
}

void main() {
  final mobile = TargetPlatformVariant(<TargetPlatform>{
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  testWidgets('glass styles never reach Android', (tester) async {
    final props = await _props<WireIconButtonProps>(
      tester,
      const NativeIconButton(
        icon: NativeIconToken.add,
        semanticLabel: 'Add',
        ios: NativeIconButtonIosOptions(style: NativeIosGlassStyle.glass),
      ),
    );
    expect(
      props.style,
      defaultTargetPlatform == TargetPlatform.iOS
          ? WireIconButtonStyle.glass
          : WireIconButtonStyle.plain,
    );
  }, variant: mobile);

  testWidgets('each platform reads its own size', (tester) async {
    final props = await _props<WireIconButtonProps>(
      tester,
      const NativeIconButton(
        icon: NativeIconToken.add,
        semanticLabel: 'Add',
        ios: NativeIconButtonIosOptions(
          controlSize: NativeIosControlSize.large,
        ),
        android: NativeIconButtonAndroidOptions(
          size: NativeAndroidButtonSize.extraSmall,
        ),
      ),
    );
    expect(
      props.size,
      defaultTargetPlatform == TargetPlatform.iOS
          ? WireAndroidButtonSize.large
          : WireAndroidButtonSize.extraSmall,
    );
  }, variant: mobile);

  testWidgets('Android options never reach iOS', (tester) async {
    final props = await _props<WireProgressProps>(
      tester,
      const NativeProgressIndicator.linear(
        android: NativeProgressAndroidOptions(wavy: true),
      ),
    );
    expect(props.wavy, defaultTargetPlatform == TargetPlatform.android);
  }, variant: mobile);

  testWidgets('a glass container draws no surface on Android', (tester) async {
    final bridge = FakeNativeBridge();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: NativeBridgeScope(
          bridge: bridge,
          child: const NativeGlassContainer(child: Text('content')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('content'), findsOneWidget);
    expect(
      bridge.allViews.length,
      defaultTargetPlatform == TargetPlatform.iOS ? 1 : 0,
    );
  }, variant: mobile);
}

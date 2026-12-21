import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_ui/native_ui.dart';
import 'package:native_ui/testing.dart';

final _navigator = GlobalKey<NavigatorState>();

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Widget _app(Widget home, [FakeNativeBridge? bridge]) => WidgetsApp(
  color: const Color(0xFF000000),
  navigatorKey: _navigator,
  builder: (_, child) =>
      NativeBridgeScope(bridge: bridge ?? FakeNativeBridge(), child: child!),
  pageRouteBuilder: <T>(settings, builder) =>
      NativePageRoute<T>(settings: settings, builder: builder),
  home: home,
);

Future<void> _backGesture(WidgetTester tester) async {
  for (final call in <MethodCall>[
    const MethodCall('startBackGesture', <String, Object>{
      'touchOffset': <double>[5, 300],
      'progress': 0.0,
      'swipeEdge': 0,
    }),
    const MethodCall('commitBackGesture'),
  ]) {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.backGesture.name,
      SystemChannels.backGesture.codec.encodeMethodCall(call),
      (_) {},
    );
  }
  await _settle(tester);
}

void main() {
  testWidgets('the back gesture leaves hidden tabs and covered pages alone', (
    tester,
  ) async {
    final tabs = <GlobalKey<NavigatorState>>[GlobalKey(), GlobalKey()];
    var visible = 0;
    late StateSetter update;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return Stack(
              children: <Widget>[
                for (final (i, key) in tabs.indexed)
                  Offstage(
                    offstage: i != visible,
                    child: TickerMode(
                      enabled: i == visible,
                      child: Navigator(
                        key: key,
                        onGenerateRoute: (_) => NativePageRoute<void>(
                          builder: (_) => Text('root $i'),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
    void push(int tab) => tabs[tab].currentState!.push(
      NativePageRoute<void>(builder: (_) => Text('detail $tab')),
    );
    push(0);
    await _settle(tester);
    update(() => visible = 1);
    await _settle(tester);
    push(1);
    await _settle(tester);

    // A sheet covers the page, so the page below must not be popped.
    unawaited(
      showNativeBottomSheet<void>(
        context: _navigator.currentContext!,
        builder: (_) => const SizedBox(height: 100),
      ),
    );
    await _settle(tester);
    await _backGesture(tester);
    expect(tabs[1].currentState!.canPop(), isTrue);
    if (_navigator.currentState!.canPop()) _navigator.currentState!.pop();
    await _settle(tester);

    await _backGesture(tester);
    expect(tabs[1].currentState!.canPop(), isFalse);
    expect(tabs[0].currentState!.canPop(), isTrue);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a zero sized window sends no zero bound to native', (
    tester,
  ) async {
    final bridge = FakeNativeBridge();
    Widget sized(double width) => _app(
      Center(
        child: SizedBox(
          width: width,
          child: const NativeSection(
            rows: <NativeListRow>[NativeListRow(title: 'Row')],
          ),
        ),
      ),
      bridge,
    );
    await tester.pumpWidget(sized(300));
    await _settle(tester);
    await tester.pumpWidget(sized(0));
    await _settle(tester);
    expect(bridge.allViews.last.lastMaxWidth, isNull);
  });
}

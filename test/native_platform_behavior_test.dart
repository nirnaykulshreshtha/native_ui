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

void main() {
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

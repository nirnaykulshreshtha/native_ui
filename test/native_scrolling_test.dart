import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit/src/bridge/messages.g.dart';
import 'package:native_ui_kit/testing.dart';

final _ios = TargetPlatformVariant.only(TargetPlatform.iOS);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _pump(
  WidgetTester tester,
  FakeNativeBridge bridge,
  Widget home,
) async {
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFF000000),
      builder: (_, _) => NativeBridgeScope(bridge: bridge, child: home),
    ),
  );
  await _settle(tester);
}

Widget _section(int i) => NativeSection(
  key: ValueKey<int>(i),
  header: 'Section $i',
  rows: <NativeListRow>[NativeListRow(title: 'Row $i')],
);

Set<String> _ids(FakeNativeBridge bridge) => <String>{
  for (final v in bridge.allViews) v.config.viewId,
};

void main() {
  testWidgets('a view that scrolls away and back is not created again', (
    tester,
  ) async {
    final bridge = FakeNativeBridge();
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      bridge,
      ListView(
        controller: controller,
        children: <Widget>[for (var i = 0; i < 20; i++) _section(i)],
      ),
    );
    final first = _ids(bridge);
    controller.jumpTo(controller.position.maxScrollExtent);
    await _settle(tester);
    expect(_ids(bridge), containsAll(first));
    controller.jumpTo(0);
    await tester.pump();
    expect(_ids(bridge), containsAll(first));
  }, variant: _ios);

  testWidgets('a long list keeps a limited number of views', (tester) async {
    final bridge = FakeNativeBridge();
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      bridge,
      ListView.builder(
        controller: controller,
        itemCount: 200,
        itemBuilder: (_, i) => _section(i),
      ),
    );
    for (var offset = 0.0; offset < 12000; offset += 400) {
      controller.jumpTo(offset);
      await _settle(tester);
    }
    expect(bridge.allViews.length, inInclusiveRange(32, 60));
  }, variant: _ios);

  testWidgets('views do not keep the pages of a page view alive', (
    tester,
  ) async {
    final bridge = FakeNativeBridge();
    final controller = PageController();
    addTearDown(controller.dispose);
    await _pump(
      tester,
      bridge,
      PageView(
        controller: controller,
        children: <Widget>[
          for (var i = 0; i < 4; i++) ListView(children: <Widget>[_section(i)]),
        ],
      ),
    );
    final first = _ids(bridge);
    controller.jumpToPage(3);
    await _settle(tester);
    expect(_ids(bridge).intersection(first), isEmpty);
  }, variant: _ios);

  testWidgets('a view that is created again starts at its last size', (
    tester,
  ) async {
    final bridge = FakeNativeBridge();
    Widget list({required bool shown}) => ListView(
      children: <Widget>[if (shown) _section(1), const Text('below')],
    );
    await _pump(tester, bridge, list(shown: true));
    final settled = tester.getTopLeft(find.text('below')).dy;
    await _pump(tester, bridge, list(shown: false));
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (_, _) =>
            NativeBridgeScope(bridge: bridge, child: list(shown: true)),
      ),
    );
    expect(tester.getTopLeft(find.text('below')).dy, settled);
  });

  group('a large title on iOS', () {
    late FakeNativeBridge bridge;
    late ScrollController controller;

    Future<void> pumpTrips(WidgetTester tester) async {
      bridge = FakeNativeBridge();
      controller = ScrollController();
      addTearDown(controller.dispose);
      await _pump(
        tester,
        bridge,
        NativeScaffold(
          appBar: const NativeAppBar(
            title: 'Trips',
            variant: NativeAppBarVariant.large,
          ),
          body: ListView(
            controller: controller,
            children: <Widget>[
              for (var i = 0; i < 60; i++)
                SizedBox(height: 50, child: Text('Trip $i')),
            ],
          ),
        ),
      );
    }

    double barHeight(WidgetTester tester) =>
        tester.getSize(find.byType(NativeAppBar)).height;

    testWidgets('shrinks with the content, which moves only as far as the '
        'finger', (tester) async {
      await pumpTrips(tester);
      expect(barHeight(tester), 106);
      expect(tester.getTopLeft(find.text('Trip 0')).dy, 106);
      for (final offset in <double>[10, 26, 40, 52, 80]) {
        controller.jumpTo(offset);
        // Frames after the jump must not move anything further.
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.getTopLeft(find.text('Trip 4')).dy, 106 + 200 - offset);
          expect(barHeight(tester), 106 - offset.clamp(0, 52));
        }
      }
    }, variant: _ios);

    testWidgets('settles to a whole height', (tester) async {
      await pumpTrips(tester);
      final gesture = await tester.startGesture(const Offset(200, 400));
      await gesture.moveBy(const Offset(0, -30));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.moveBy(const Offset(0, 1));
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.up();
      await _settle(tester);
      expect(<double>[0, 52], contains(controller.offset));
    }, variant: _ios);

    testWidgets('sends nothing to native until it is fully collapsed', (
      tester,
    ) async {
      await pumpTrips(tester);
      WireViewConfig bar() => bridge.allViews
          .lastWhere((v) => v.config.props is WireAppBarProps)
          .config;
      final revision = bar().revision;
      controller.jumpTo(30);
      await tester.pump();
      await tester.pump();
      expect(bar().revision, revision);
      controller.jumpTo(200);
      await _settle(tester);
      expect((bar().props as WireAppBarProps).scrolled, isTrue);
    }, variant: _ios);
  });
}

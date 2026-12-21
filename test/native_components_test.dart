import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit/src/bridge/messages.g.dart';
import 'package:native_ui_kit/testing.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  FakeNativeBridge? bridge,
  EdgeInsets padding = EdgeInsets.zero,
  EdgeInsets viewInsets = EdgeInsets.zero,
}) async {
  Widget tree = Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(
        size: const Size(800, 600),
        padding: padding,
        viewInsets: viewInsets,
      ),
      child: child,
    ),
  );
  if (bridge != null) tree = NativeBridgeScope(bridge: bridge, child: tree);
  await tester.pumpWidget(tree);
  await tester.pump();
  await tester.pump();
}

T _props<T extends WireComponentProps>(FakeNativeBridge bridge) =>
    bridge.allViews.map((v) => v.config.props).whereType<T>().single;

FakeRecordedView _view<T extends WireComponentProps>(FakeNativeBridge bridge) =>
    bridge.allViews.singleWhere((v) => v.config.props is T);

const _destinations = <NativeNavigationDestination>[
  NativeNavigationDestination(icon: NativeIconToken.home, label: 'Home'),
  NativeNavigationDestination(
    icon: NativeIconToken.mail,
    label: 'Inbox',
    badge: '3',
  ),
  NativeNavigationDestination(
    icon: NativeIconToken.person,
    label: 'Profile',
    enabled: false,
  ),
];

void main() {
  testWidgets('every component lays out in a Column and Row', (tester) async {
    final bridge = FakeNativeBridge();
    await _pump(
      tester,
      bridge: bridge,
      SingleChildScrollView(
        child: Column(
          children: <Widget>[
            const Row(
              children: <Widget>[
                NativeText('Hello'),
                NativeIcon(NativeIconToken.star),
                SizedBox(height: 20, child: NativeDivider.vertical()),
              ],
            ),
            const NativeDivider(),
            const NativeCard(child: Text('Card')),
            const NativeGlassContainer(child: Text('Glass')),
            const NativeAppBar(title: 'Title'),
            NativeNavigationBar(
              destinations: _destinations,
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
            NativeTabBar(
              destinations: _destinations,
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
            SizedBox(
              height: 300,
              child: NativeNavigationRail(
                destinations: _destinations,
                selectedIndex: 0,
                onDestinationSelected: (_) {},
              ),
            ),
            NativeFloatingToolbar(
              items: <NativeBarItem>[
                NativeBarItem(icon: NativeIconToken.add, onPressed: () {}),
              ],
            ),
            const NativeBottomAppBar(items: <NativeBarItem>[]),
            const NativeSection(
              rows: <NativeListRow>[NativeListRow(title: 'Row')],
            ),
            const NativeListTile(row: NativeListRow(title: 'Tile')),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // The glass container has no native view on Android.
    expect(bridge.allViews, hasLength(13));
    expect(find.text('Card'), findsOneWidget);
    expect(find.text('Glass'), findsOneWidget);
  });

  testWidgets('app bar covers the top inset and routes item presses', (
    tester,
  ) async {
    final bridge = FakeNativeBridge();
    final pressed = <String>[];
    await _pump(
      tester,
      bridge: bridge,
      padding: const EdgeInsets.only(top: 50),
      Column(
        children: <Widget>[
          NativeAppBar(
            title: 'Inbox',
            leading: NativeBarItem(
              icon: NativeIconToken.arrowBack,
              onPressed: () => pressed.add('back'),
            ),
            actions: <NativeBarItem>[
              NativeBarItem(
                icon: NativeIconToken.search,
                onPressed: () => pressed.add('search'),
              ),
              const NativeBarItem(label: 'Disabled'),
            ],
          ),
        ],
      ),
    );
    final props = _props<WireAppBarProps>(bridge);
    expect(props.topInset, 50);
    expect(props.actions[1].enabled, isFalse);
    expect(tester.getSize(find.byType(NativeAppBar)).height, 64 + 50);

    final id = _view<WireAppBarProps>(bridge).config.viewId;
    for (final index in <int>[-1, 0, 1, 7]) {
      bridge.simulateEvent(id, WireItemPressedEvent(index: index));
    }
    expect(pressed, <String>['back', 'search']);
  });

  testWidgets('a declined selection is sent back to native', (tester) async {
    final bridge = FakeNativeBridge();
    final requested = <int>[];
    await _pump(
      tester,
      bridge: bridge,
      NativeNavigationBar(
        destinations: _destinations,
        selectedIndex: 0,
        onDestinationSelected: requested.add,
      ),
    );
    final view = _view<WireDestinationsProps>(bridge);
    final before = view.config.revision;
    bridge.simulateEvent(view.config.viewId, WireItemPressedEvent(index: 1));
    await tester.pump();
    await tester.pump();

    expect(requested, <int>[1]);
    final after = _view<WireDestinationsProps>(bridge).config;
    expect(after.revision, greaterThan(before));
    expect(after.ackedEventSequence, 1);
    expect((after.props as WireDestinationsProps).selectedIndex, 0);

    // A disabled destination never reaches the app.
    bridge.simulateEvent(view.config.viewId, WireItemPressedEvent(index: 2));
    await tester.pump();
    expect(requested, <int>[1]);
  });

  testWidgets('list switches are controlled by the app', (tester) async {
    final bridge = FakeNativeBridge();
    var wifi = false;
    var taps = 0;
    await _pump(
      tester,
      bridge: bridge,
      StatefulBuilder(
        builder: (context, setState) => SingleChildScrollView(
          child: NativeSection(
            rows: <NativeListRow>[
              NativeListRow(
                title: 'Wi-Fi',
                accessory: NativeListAccessory.toggle,
                value: wifi,
                onChanged: (v) => setState(() => wifi = v),
              ),
              NativeListRow(title: 'VPN', onTap: () => taps++),
              const NativeListRow(
                title: 'Locked',
                accessory: NativeListAccessory.toggle,
              ),
            ],
          ),
        ),
      ),
    );
    final id = _view<WireListSectionProps>(bridge).config.viewId;
    bridge
      ..simulateEvent(id, WireItemToggledEvent(index: 0, value: true))
      ..simulateEvent(id, WireItemPressedEvent(index: 1));
    await tester.pump();
    await tester.pump();
    expect(wifi, isTrue);
    expect(taps, 1);
    final rows = _props<WireListSectionProps>(bridge).rows;
    expect(rows[0].value, isTrue);
    expect(rows[2].enabled, isFalse);
    expect(_view<WireListSectionProps>(bridge).config.ackedEventSequence, 2);
  });

  testWidgets('decorative surfaces let taps reach Flutter', (tester) async {
    final bridge = FakeNativeBridge();
    var taps = 0;
    await _pump(
      tester,
      bridge: bridge,
      Center(
        child: NativeCard(onTap: () => taps++, child: const Text('Tap me')),
      ),
    );
    await tester.tap(find.text('Tap me'));
    expect(taps, 1);
    final config = _view<WireSurfaceProps>(bridge).config;
    expect(config.fillWidth && config.fillHeight, isTrue);
  });

  testWidgets('scaffold fits the body around bars and the keyboard', (
    tester,
  ) async {
    Future<(Rect, EdgeInsets)> layout({
      required bool extend,
      double keyboard = 0,
    }) async {
      late EdgeInsets bodyPadding;
      await _pump(
        tester,
        bridge: FakeNativeBridge(),
        padding: const EdgeInsets.only(top: 40, bottom: 20),
        viewInsets: EdgeInsets.only(bottom: keyboard),
        NativeScaffold(
          key: UniqueKey(),
          extendBodyBehindBottomBar: extend,
          appBar: const NativeAppBar(title: 'Title'),
          body: Builder(
            builder: (context) {
              bodyPadding = MediaQuery.paddingOf(context);
              return const SizedBox.expand(key: ValueKey<String>('body'));
            },
          ),
          bottomBar: NativeNavigationBar(
            destinations: _destinations,
            selectedIndex: 0,
            onDestinationSelected: (_) {},
          ),
        ),
      );
      await tester.pump();
      return (
        tester.getRect(find.byKey(const ValueKey<String>('body'))),
        bodyPadding,
      );
    }

    final (above, abovePadding) = await layout(extend: false);
    expect(above.top, 104);
    expect(above.bottom, 500);
    expect(abovePadding, EdgeInsets.zero);

    final (behind, behindPadding) = await layout(extend: true);
    expect(behind.bottom, 600);
    expect(behindPadding.bottom, 100);

    final (typing, typingPadding) = await layout(extend: true, keyboard: 300);
    expect(typing.bottom, 300);
    expect(typingPadding.bottom, 0);
  });

  testWidgets('fallbacks stay usable without a native backend', (tester) async {
    var selected = -1;
    await _pump(
      tester,
      NativeTabBar(
        destinations: _destinations,
        selectedIndex: 0,
        onDestinationSelected: (i) => selected = i,
      ),
    );
    await tester.tap(find.text('Inbox'));
    expect(selected, 1);
  });
}

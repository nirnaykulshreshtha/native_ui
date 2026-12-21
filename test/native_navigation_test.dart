import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit/src/bridge/messages.g.dart';
import 'package:native_ui_kit/src/widgets/indicators/native_indicators.dart';
import 'package:native_ui_kit/testing.dart';

final _navigator = GlobalKey<NavigatorState>();

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

Future<FakeNativeBridge> _pumpApp(WidgetTester tester, Widget home) async {
  final bridge = FakeNativeBridge();
  await tester.pumpWidget(
    WidgetsApp(
      color: const Color(0xFF000000),
      navigatorKey: _navigator,
      builder: (_, child) => NativeBridgeScope(bridge: bridge, child: child!),
      pageRouteBuilder: <T>(settings, builder) =>
          NativePageRoute<T>(settings: settings, builder: builder),
      home: home,
    ),
  );
  await _settle(tester);
  return bridge;
}

FakeRecordedView _last<T extends WireComponentProps>(FakeNativeBridge bridge) =>
    bridge.allViews.lastWhere((v) => v.config.props is T);

Widget _page(String title) => NativeScaffold(
  appBar: NativeAppBar(title: title),
  body: Center(child: Text('$title body')),
);

void main() {
  testWidgets('the bar adds a back button that pops the page', (tester) async {
    final bridge = await _pumpApp(tester, _page('First'));
    expect(
      (_last<WireAppBarProps>(bridge).config.props as WireAppBarProps).leading,
      isNull,
    );
    _navigator.currentState!.push(
      NativePageRoute<void>(builder: (_) => _page('Second')),
    );
    await _settle(tester);
    final bar = _last<WireAppBarProps>(bridge);
    expect((bar.config.props as WireAppBarProps).leading, isNotNull);

    bridge.simulateEvent(bar.config.viewId, WireItemPressedEvent(index: -1));
    await _settle(tester);
    expect(find.text('Second body'), findsNothing);
    expect(find.text('First body'), findsOneWidget);
  });

  testWidgets('swiping from the edge goes back on iOS', (tester) async {
    await _pumpApp(tester, _page('First'));
    _navigator.currentState!.push(
      NativePageRoute<void>(builder: (_) => _page('Second')),
    );
    await _settle(tester);

    // A short swipe returns to the page.
    await tester.dragFrom(const Offset(5, 300), const Offset(120, 0));
    await _settle(tester);
    expect(find.text('Second body'), findsOneWidget);

    await tester.dragFrom(const Offset(5, 300), const Offset(600, 0));
    await _settle(tester);
    expect(find.text('Second body'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a blocked page ignores the back swipe', (tester) async {
    await _pumpApp(tester, _page('First'));
    _navigator.currentState!.push(
      NativePageRoute<void>(
        builder: (_) => PopScope(canPop: false, child: _page('Second')),
      ),
    );
    await _settle(tester);
    await tester.dragFrom(const Offset(5, 300), const Offset(600, 0));
    await _settle(tester);
    expect(find.text('Second body'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a large bar collapses while the body is scrolled', (
    tester,
  ) async {
    final bridge = await _pumpApp(
      tester,
      NativeScaffold(
        appBar: const NativeAppBar(
          title: 'Trips',
          variant: NativeAppBarVariant.large,
        ),
        body: ListView.builder(
          itemCount: 60,
          itemBuilder: (_, i) => SizedBox(height: 50, child: Text('Trip $i')),
        ),
      ),
    );
    bool scrolled() =>
        (_last<WireAppBarProps>(bridge).config.props as WireAppBarProps)
            .scrolled;
    expect(scrolled(), isFalse);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await _settle(tester);
    expect(scrolled(), isTrue);
    await tester.drag(find.byType(ListView), const Offset(0, 900));
    await _settle(tester);
    expect(scrolled(), isFalse);
  });

  group('overlays', () {
    late BuildContext context;
    Future<FakeNativeBridge> pumpHome(WidgetTester tester) => _pumpApp(
      tester,
      Builder(
        builder: (c) {
          context = c;
          return const Center(child: Text('home'));
        },
      ),
    );

    testWidgets('a dialog returns the value of the chosen action', (
      tester,
    ) async {
      final bridge = await pumpHome(tester);
      Future<bool?> open() => showNativeDialog<bool>(
        context: context,
        title: 'Delete?',
        actions: const <NativeDialogAction<bool>>[
          NativeDialogAction<bool>(label: 'Cancel', isCancel: true),
          NativeDialogAction<bool>(label: 'Delete', value: true),
        ],
      );
      for (final (index, expected) in <(int, bool?)>[(1, true), (-1, null)]) {
        final result = open();
        await _settle(tester);
        bridge.simulateEvent(
          _last<WireDialogProps>(bridge).config.viewId,
          WireItemPressedEvent(index: index),
        );
        await _settle(tester);
        expect(await result, expected);
        expect(
          bridge.allViews.where((v) => v.config.props is WireDialogProps),
          isEmpty,
        );
      }
    });

    testWidgets('a sheet closes by back, by drag, and by tapping outside', (
      tester,
    ) async {
      await pumpHome(tester);
      void open() => showNativeBottomSheet<void>(
        context: context,
        builder: (_) => const SizedBox(height: 240, child: Text('sheet')),
      );

      open();
      await _settle(tester);
      expect(find.text('sheet'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await _settle(tester);
      expect(find.text('sheet'), findsNothing);

      open();
      await _settle(tester);
      await tester.drag(find.text('sheet'), const Offset(0, 400));
      await _settle(tester);
      expect(find.text('sheet'), findsNothing);

      open();
      await _settle(tester);
      await tester.tapAt(const Offset(400, 40));
      await _settle(tester);
      expect(find.text('sheet'), findsNothing);
    });

    testWidgets('a sheet that must stay ignores all of them', (tester) async {
      await pumpHome(tester);
      unawaited(
        showNativeBottomSheet<void>(
          context: context,
          dismissible: false,
          builder: (_) => const SizedBox(height: 240, child: Text('sheet')),
        ),
      );
      await _settle(tester);
      await tester.binding.handlePopRoute();
      await tester.drag(find.text('sheet'), const Offset(0, 400));
      await tester.tapAt(const Offset(400, 40));
      await _settle(tester);
      expect(find.text('sheet'), findsOneWidget);
    });

    testWidgets('a snackbar leaves by itself and one replaces another', (
      tester,
    ) async {
      final bridge = await pumpHome(tester);
      Iterable<String> messages() => bridge.allViews
          .map((v) => v.config.props)
          .whereType<WireBannerProps>()
          .map((p) => p.message);
      showNativeSnackbar(context: context, message: 'one');
      await _settle(tester);
      showNativeSnackbar(context: context, message: 'two');
      await _settle(tester);
      expect(messages(), <String>['two']);
      await tester.pump(const Duration(seconds: 5));
      await _settle(tester);
      expect(messages(), isEmpty);
    });

    testWidgets('a snackbar stays above the bottom bar', (tester) async {
      await _pumpApp(
        tester,
        NativeScaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox.expand();
            },
          ),
          bottomBar: const SizedBox(height: 90),
        ),
      );
      showNativeSnackbar(context: context, message: 'one');
      await _settle(tester);
      expect(
        tester.getRect(find.byType(NativeMessageSurface)).bottom,
        600 - 90 - 16,
      );
      await tester.pump(const Duration(seconds: 5));
      await _settle(tester);
    });

    testWidgets('a popover stays on screen next to its control', (
      tester,
    ) async {
      await pumpHome(tester);
      unawaited(
        showNativePopover<void>(
          context: context,
          builder: (_) => const Text('details'),
        ),
      );
      await _settle(tester);
      final rect = tester.getRect(find.text('details'));
      expect(const Rect.fromLTWH(0, 0, 800, 600).contains(rect.center), isTrue);
      await tester.tapAt(const Offset(2, 2));
      await _settle(tester);
      expect(find.text('details'), findsNothing);
    });

    testWidgets('a tooltip shows on hold and a context menu runs its item', (
      tester,
    ) async {
      var copied = false;
      final bridge = await _pumpApp(
        tester,
        Column(
          children: <Widget>[
            const NativeTooltip(message: 'Help', child: Text('tip')),
            NativeContextMenu(
              items: <NativeMenuItem>[
                NativeMenuItem(title: 'Copy', onSelected: () => copied = true),
              ],
              child: const Text('menu'),
            ),
          ],
        ),
      );
      await tester.longPress(find.text('tip'));
      await _settle(tester);
      expect(
        (_last<WireBannerProps>(bridge).config.props as WireBannerProps)
            .message,
        'Help',
      );
      await tester.pump(const Duration(seconds: 3));
      await _settle(tester);

      await tester.longPress(find.text('menu'));
      await _settle(tester);
      bridge.simulateEvent(
        _last<WireDialogProps>(bridge).config.viewId,
        WireItemPressedEvent(index: 0),
      );
      await _settle(tester);
      expect(copied, isTrue);
    });
  });
}

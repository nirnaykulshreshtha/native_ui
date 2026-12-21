import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_ui_kit/src/bridge/messages.g.dart';
import 'package:native_ui_kit/testing.dart';
import 'package:native_ui_kit_example/main.dart';
import 'package:native_ui_kit_example/src/catalog.dart';
import 'package:native_ui_kit_example/src/pages/developer_page.dart';

/// Runs the frames of a page or sheet transition. Never settles, because
/// native loading indicators may animate forever.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

/// Sends a tap on the newest native list row called [title].
Future<void> _tapRow(
  WidgetTester tester,
  FakeNativeBridge bridge,
  String title,
) async {
  for (final view in bridge.allViews.reversed) {
    final props = view.config.props;
    if (props is! WireListSectionProps) continue;
    final index = props.rows.indexWhere((row) => row.title == title);
    if (index < 0) continue;
    bridge.simulateEvent(
      view.config.viewId,
      WireItemPressedEvent(index: index),
    );
    return _settle(tester);
  }
  fail('No native row called "$title".');
}

FakeRecordedView _view(FakeNativeBridge bridge, String testId) =>
    bridge.allViews.lastWhere((v) => v.config.testId == testId);

Future<FakeNativeBridge> _pumpApp(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1200, 9000)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final bridge = FakeNativeBridge();
  await tester.pumpWidget(NativeUiExampleApp(bridge: bridge));
  await _settle(tester);
  return bridge;
}

Future<void> _selectTab(
  WidgetTester tester,
  FakeNativeBridge bridge,
  int index,
) async {
  bridge.simulateEvent(
    _view(bridge, 'shell_navigation_bar').config.viewId,
    WireItemPressedEvent(index: index),
  );
  await _settle(tester);
}

final _bothPlatforms = TargetPlatformVariant(<TargetPlatform>{
  TargetPlatform.android,
  TargetPlatform.iOS,
});

void main() {
  testWidgets('the app works without a native backend', (tester) async {
    await tester.pumpWidget(const NativeUiExampleApp());
    await _settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Button'), findsOneWidget);

    for (final tab in <String>['Foundations', 'Settings', 'Search']) {
      await tester.tap(find.text(tab).last);
      await _settle(tester);
      expect(tester.takeException(), isNull, reason: tab);
    }
  });

  testWidgets('every page opens and the back button returns', (tester) async {
    final bridge = await _pumpApp(tester);
    for (final (tab, groups) in [
      (0, kComponentGroups),
      (1, kFoundationGroups),
    ]) {
      await _selectTab(tester, bridge, tab);
      for (final entry in groups.expand((g) => g.entries)) {
        await _tapRow(tester, bridge, entry.title);
        expect(tester.takeException(), isNull, reason: entry.id);
        final page = find.byKey(ValueKey<String>('page_${entry.id}'));
        expect(page, findsOneWidget, reason: entry.id);

        // The bar adds the back button by itself.
        final bar = _view(bridge, 'app_bar_${entry.title}');
        expect((bar.config.props as WireAppBarProps).leading, isNotNull);
        bridge.simulateEvent(
          bar.config.viewId,
          WireItemPressedEvent(index: -1),
        );
        await _settle(tester);
        expect(page, findsNothing, reason: entry.id);
        expect(tester.takeException(), isNull, reason: entry.id);
      }
    }
  });

  testWidgets('the system back button leaves the page, not the app', (
    tester,
  ) async {
    final bridge = await _pumpApp(tester);
    await _tapRow(tester, bridge, 'Switch');
    expect(find.byKey(const ValueKey<String>('page_switch')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.byKey(const ValueKey<String>('page_switch')), findsNothing);
    expect(find.byType(CatalogShell), findsOneWidget);
  });

  testWidgets('a tab keeps its page while another one is visible', (
    tester,
  ) async {
    final bridge = await _pumpApp(tester);
    await _tapRow(tester, bridge, 'Switch');
    await _selectTab(tester, bridge, 2);
    await _selectTab(tester, bridge, 0);
    expect(find.byKey(const ValueKey<String>('page_switch')), findsOneWidget);
  });

  testWidgets('options and native events change the demo', (tester) async {
    final bridge = await _pumpApp(tester);
    await _tapRow(tester, bridge, 'Switch');
    WireToggleProps demo() =>
        _view(bridge, 'demo_switch').config.props as WireToggleProps;
    expect(demo().value, isTrue);

    bridge.simulateEvent(
      _view(bridge, 'demo_switch').config.viewId,
      WireToggledEvent(value: false),
    );
    await _settle(tester);
    expect(demo().value, isFalse);
  });

  testWidgets('a choice opens a sheet and applies the picked value', (
    tester,
  ) async {
    final bridge = await _pumpApp(tester);
    await _tapRow(tester, bridge, 'Button');
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _tapRow(tester, bridge, 'Style');
      await _tapRow(tester, bridge, 'customGlass');
      expect(
        _view(bridge, 'demo_button').button.iosOptions!.style,
        WireIosButtonStyle.customGlass,
      );
    } else {
      await _tapRow(tester, bridge, 'Size');
      await _tapRow(tester, bridge, 'extraLarge');
      expect(
        _view(bridge, 'demo_button').button.androidOptions!.size,
        WireAndroidButtonSize.extraLarge,
      );
    }
  }, variant: _bothPlatforms);

  testWidgets('a page shows only the options of its platform', (tester) async {
    final bridge = await _pumpApp(tester);
    await _tapRow(tester, bridge, 'Button');
    final rows = <String>[
      for (final view in bridge.allViews)
        if (view.config.props case final WireListSectionProps section)
          for (final row in section.rows) row.title,
    ];
    final ios = defaultTargetPlatform == TargetPlatform.iOS;
    expect(rows.contains('Glass'), ios);
    expect(rows.contains('Pressed shape'), !ios);
  }, variant: _bothPlatforms);

  testWidgets('the search filters the catalog', (tester) async {
    final bridge = await _pumpApp(tester);
    await _selectTab(tester, bridge, 3);
    bridge.simulateEvent(
      _view(bridge, 'catalog_search').config.viewId,
      WireTextChangedEvent(text: 'wheel'),
    );
    await _settle(tester);
    expect(
      find.byKey(const ValueKey<String>('group_Selection')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('group_Presentations')),
      findsNothing,
    );
  });

  testWidgets('settings change the theme of native views', (tester) async {
    final bridge = await _pumpApp(tester);
    await _selectTab(tester, bridge, 2);
    await _tapRow(tester, bridge, 'Color scheme');
    await _tapRow(tester, bridge, 'Dark');
    expect(
      _view(bridge, 'settings_appearance').config.theme.brightnessOverride,
      WireBrightnessOverride.dark,
    );
  });

  testWidgets('the app lays out right to left at the largest text size', (
    tester,
  ) async {
    final bridge = await _pumpApp(tester);
    await _selectTab(tester, bridge, 2);
    await _tapRow(tester, bridge, 'Layout direction');
    await _tapRow(tester, bridge, 'Right to left');
    await _tapRow(tester, bridge, 'Text size');
    await _tapRow(tester, bridge, 'Accessibility (200%)');
    await _selectTab(tester, bridge, 1);
    for (final title in <String>['Colors', 'Typography', 'Motion']) {
      await _tapRow(tester, bridge, title);
      expect(tester.takeException(), isNull, reason: title);
      await tester.binding.handlePopRoute();
      await _settle(tester);
    }
  });

  testWidgets('the developer contacts open their links', (tester) async {
    final opened = <String>[];
    final original = openExternalLink;
    openExternalLink = (uri) async {
      opened.add('$uri');
      return true;
    };
    addTearDown(() => openExternalLink = original);

    final bridge = await _pumpApp(tester);
    await _selectTab(tester, bridge, 2);
    await _tapRow(tester, bridge, 'About the developer');
    for (final title in <String>['Email', 'Phone', 'WhatsApp', 'GitHub']) {
      await _tapRow(tester, bridge, title);
    }

    expect(opened, <String>[
      'mailto:nirnaykulshreshtha@gmail.com',
      'tel:+919807564282',
      'https://wa.me/919807564282',
      'https://github.com/nirnaykulshreshtha',
    ]);
  }, variant: _bothPlatforms);
}

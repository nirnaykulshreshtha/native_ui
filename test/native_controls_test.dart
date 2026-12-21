import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:native_ui_kit/native_ui_kit.dart';
import 'package:native_ui_kit/src/bridge/messages.g.dart';
import 'package:native_ui_kit/testing.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeNativeBridge bridge,
  Widget child,
) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(size: Size(800, 600)),
        child: NativeBridgeScope(
          bridge: bridge,
          child: Overlay(
            initialEntries: <OverlayEntry>[OverlayEntry(builder: (_) => child)],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// Rebuilds [builder] whenever the test calls `set`.
class _Host extends StatefulWidget {
  const _Host(this.builder);

  final Widget Function(StateSetter set) builder;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  @override
  Widget build(BuildContext context) => Center(child: widget.builder(setState));
}

FakeRecordedView _view(FakeNativeBridge bridge) => bridge.allViews.single;

T _props<T extends WireComponentProps>(FakeNativeBridge bridge) =>
    _view(bridge).config.props as T;

Future<void> _send(
  WidgetTester tester,
  FakeNativeBridge bridge,
  WireEventPayload event,
) async {
  bridge.simulateEvent(_view(bridge).config.viewId, event);
  await tester.pump();
  await tester.pump();
}

void main() {
  late FakeNativeBridge bridge;
  setUp(() => bridge = FakeNativeBridge());

  testWidgets('every control lays out in a Column and a Row', (tester) async {
    tester.view.physicalSize = const Size(2400, 12000);
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      bridge,
      SingleChildScrollView(
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                NativeSwitch(value: true, onChanged: (_) {}),
                NativeCheckbox(value: null, tristate: true, onChanged: (_) {}),
                NativeToggleButton(value: true, label: 'On', onChanged: (_) {}),
                const NativeChip(label: 'Chip'),
                const NativeIconButton(
                  icon: NativeIconToken.add,
                  semanticLabel: 'Add',
                ),
                const NativeBadge(label: '3'),
                const NativeLoadingIndicator(),
                const NativeContainedLoadingIndicator(),
                const NativeProgressIndicator.circular(value: 0.5),
              ],
            ),
            NativeSlider(value: 0.5, onChanged: (_) {}),
            NativeRangeSlider(
              values: const (start: 0.2, end: 0.8),
              onChanged: (_) {},
            ),
            NativeStepper(value: 1, onChanged: (_) {}),
            for (final style in NativePickerStyle.values)
              NativePicker<int>(
                value: 1,
                style: style,
                options: const <NativeOption<int>>[
                  NativeOption<int>(value: 1, label: 'One'),
                  NativeOption<int>(value: 2, label: 'Two'),
                ],
                onChanged: (_) {},
              ),
            NativeDatePicker(value: DateTime(2027), onChanged: (_) {}),
            NativeDateRangePicker(value: null, onChanged: (_) {}),
            NativeTimePicker(value: (hour: 9, minute: 0), onChanged: (_) {}),
            NativeTextField(value: '', onChanged: (_) {}),
            NativeSearchBar(value: '', onChanged: (_) {}),
            NativeTextEditor(value: '', onChanged: (_) {}),
            const NativeProgressIndicator.linear(),
            const NativeBanner(message: 'Offline'),
            const NativeRichText(spans: <NativeTextSpan>[NativeTextSpan('a')]),
            NativeImage(source: NativeImageSource.asset('a.png'), height: 100),
            const NativeCarousel(
              items: <NativeCarouselItem>[NativeCarouselItem(title: 'A')],
            ),
            NativeLink('Link', onPressed: () {}),
            const NativeMenu(label: 'Menu', items: <NativeMenuItem>[]),
            NativeSplitButton(
              label: 'Split',
              onPressed: () {},
              items: const <NativeMenuItem>[],
            ),
            NativeButtonGroup(
              items: <NativeBarItem>[
                NativeBarItem(label: 'A', onPressed: () {}),
              ],
            ),
            NativeFloatingActionButton(
              icon: NativeIconToken.add,
              semanticLabel: 'Add',
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // Every component but the iOS-only glass surface.
    expect(bridge.allViews, hasLength(31));
    final covered = bridge.allViews.map((v) => v.config.props.runtimeType);
    expect(covered, containsAll(<Type>[WireToggleProps, WireDateProps]));
  });

  testWidgets('a controlled switch follows Dart, even when it refuses', (
    tester,
  ) async {
    var accept = false;
    var value = false;
    await _pump(
      tester,
      bridge,
      _Host(
        (set) => NativeSwitch(
          value: value,
          onChanged: (v) {
            if (accept) set(() => value = v);
          },
        ),
      ),
    );
    final before = _view(bridge).config.revision;
    await _send(tester, bridge, WireToggledEvent(value: true));
    // Dart sends its own value back so the native switch returns.
    expect(_props<WireToggleProps>(bridge).value, isFalse);
    expect(_view(bridge).config.revision, greaterThan(before));
    expect(_view(bridge).config.ackedEventSequence, 1);

    accept = true;
    await _send(tester, bridge, WireToggledEvent(value: true));
    expect(_props<WireToggleProps>(bridge).value, isTrue);
  });

  testWidgets('a slider separates start, change, and end', (tester) async {
    final log = <String>[];
    await _pump(
      tester,
      bridge,
      NativeSlider(
        value: 10,
        max: 100,
        divisions: 10,
        onChangeStart: (v) => log.add('start $v'),
        onChanged: (v) => log.add('change $v'),
        onChangeEnd: (v) => log.add('end $v'),
      ),
    );
    expect(_props<WireSliderProps>(bridge).steps, 10);
    for (final (phase, value) in <(WireChangePhase, double)>[
      (WireChangePhase.start, 10),
      (WireChangePhase.change, 20),
      (WireChangePhase.end, 20),
    ]) {
      await _send(tester, bridge, WireRangeEvent(phase: phase, start: value));
    }
    expect(log, <String>['start 10.0', 'change 20.0', 'end 20.0']);
  });

  testWidgets('a picker reports the value behind the chosen row', (
    tester,
  ) async {
    String? picked;
    await _pump(
      tester,
      bridge,
      NativePicker<String>(
        value: 'unknown',
        options: const <NativeOption<String>>[
          NativeOption<String>(value: 's', label: 'Small'),
          NativeOption<String>(value: 'm', label: 'Medium'),
        ],
        onChanged: (v) => picked = v,
      ),
    );
    expect(_props<WirePickerProps>(bridge).selectedIndex, -1);
    await _send(tester, bridge, WireItemPressedEvent(index: 1));
    expect(picked, 'm');
  });

  testWidgets('a button group keeps one or several selections', (tester) async {
    var selected = const <int>{0};
    Widget group(NativeGroupSelection selection) => _Host(
      (set) => NativeButtonGroup.selectable(
        selection: selection,
        selected: selected,
        onSelectionChanged: (v) => set(() => selected = v),
        items: const <NativeBarItem>[
          NativeBarItem(label: 'A'),
          NativeBarItem(label: 'B'),
        ],
      ),
    );
    await _pump(tester, bridge, group(NativeGroupSelection.multiple));
    await _send(tester, bridge, WireItemToggledEvent(index: 1, value: true));
    expect(selected, <int>{0, 1});
    await _send(tester, bridge, WireItemToggledEvent(index: 0, value: false));
    expect(selected, <int>{1});
  });

  testWidgets('menu items and the split button call their own callbacks', (
    tester,
  ) async {
    final log = <String>[];
    await _pump(
      tester,
      bridge,
      NativeSplitButton(
        label: 'Send',
        onPressed: () => log.add('send'),
        items: <NativeMenuItem>[
          NativeMenuItem(title: 'Later', onSelected: () => log.add('later')),
        ],
      ),
    );
    await _send(tester, bridge, WireItemPressedEvent(index: -1));
    await _send(tester, bridge, WireItemPressedEvent(index: 0));
    await _send(tester, bridge, WireItemPressedEvent(index: 9));
    expect(log, <String>['send', 'later']);
  });

  testWidgets('a chip can be pressed and removed', (tester) async {
    final log = <String>[];
    await _pump(
      tester,
      bridge,
      NativeChip(
        label: 'Ada',
        kind: NativeChipKind.input,
        onPressed: () => log.add('press'),
        onRemoved: () => log.add('remove'),
      ),
    );
    expect(_props<WireChipProps>(bridge).removable, isTrue);
    await _send(tester, bridge, WireItemPressedEvent(index: 0));
    await _send(tester, bridge, WireItemPressedEvent(index: -1));
    expect(log, <String>['press', 'remove']);
  });

  testWidgets('text follows the app and focus follows the node', (
    tester,
  ) async {
    var text = 'a';
    String? submitted;
    late StateSetter rebuild;
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await _pump(
      tester,
      bridge,
      _Host((set) {
        rebuild = set;
        return NativeTextField(
          value: text,
          focusNode: focus,
          maxLength: 5,
          onChanged: (v) => set(() => text = v),
          onSubmitted: (v) => submitted = v,
        );
      }),
    );
    await _send(tester, bridge, WireFocusEvent(focused: true));
    expect(focus.hasFocus, isTrue);
    await _send(tester, bridge, WireTextChangedEvent(text: 'ab'));
    expect(text, 'ab');
    expect(_props<WireTextFieldProps>(bridge).text, 'ab');
    expect(_view(bridge).config.ackedEventSequence, 2);
    await _send(tester, bridge, WireTextSubmittedEvent(text: 'ab'));
    expect(submitted, 'ab');

    rebuild(() => text = '');
    await tester.pump();
    await tester.pump();
    expect(_props<WireTextFieldProps>(bridge).text, isEmpty);

    focus.unfocus();
    await tester.pump();
    await tester.pump();
    expect(_props<WireTextFieldProps>(bridge).focused, isFalse);
  });

  testWidgets('dates keep their wall-clock time', (tester) async {
    DateTime? picked;
    await _pump(
      tester,
      bridge,
      NativeDatePicker(
        value: DateTime(2027, 3, 28, 2, 30),
        includeTime: true,
        onChanged: (v) => picked = v,
      ),
    );
    final props = _props<WireDateProps>(bridge);
    expect(
      props.startMs,
      DateTime.utc(2027, 3, 28, 2, 30).millisecondsSinceEpoch,
    );
    await _send(
      tester,
      bridge,
      WireDateEvent(
        startMs: DateTime.utc(2027, 10, 31, 1, 15).millisecondsSinceEpoch,
      ),
    );
    expect(picked, DateTime(2027, 10, 31, 1, 15));
  });

  testWidgets('rich text links call their own callback', (tester) async {
    var taps = 0;
    await _pump(
      tester,
      bridge,
      NativeRichText(
        spans: <NativeTextSpan>[
          const NativeTextSpan('Read the '),
          NativeTextSpan('terms', onTap: () => taps++),
        ],
      ),
    );
    expect(
      _props<WireRichTextProps>(bridge).spans.map((s) => s.tappable),
      <bool>[false, true],
    );
    await _send(tester, bridge, WireItemPressedEvent(index: 1));
    await _send(tester, bridge, WireItemPressedEvent(index: 0));
    expect(taps, 1);
  });

  testWidgets('an icon button toggles and shows its badge', (tester) async {
    bool? toggled;
    await _pump(
      tester,
      bridge,
      NativeIconButton.toggle(
        icon: NativeIconToken.favoriteOutline,
        semanticLabel: 'Favorite',
        selected: false,
        onChanged: (v) => toggled = v,
      ),
    );
    expect(_view(bridge).config.semanticLabel, 'Favorite');
    await _send(tester, bridge, WireToggledEvent(value: true));
    expect(toggled, isTrue);
  });

  testWidgets('colors come from the device when it has them', (tester) async {
    late NativeColors colors;
    final native = _ColorBridge();
    await _pump(
      tester,
      native,
      NativeColorScope(
        child: Builder(
          builder: (context) {
            colors = NativeColors.of(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    await tester.pump();
    expect(colors.accent, const Color(0xFF112233));
  });

  testWidgets('motion stops when the device asks for it', (tester) async {
    late Duration duration;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            duration = NativeMotion.resolve(context, NativeMotion.long);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(duration, Duration.zero);
  });
}

class _ColorBridge extends FakeNativeBridge {
  @override
  Future<WireColors?> getColors(WireThemeContext theme) async => WireColors(
    accent: 0xFF112233,
    onAccent: 0xFFFFFFFF,
    accentContainer: 0xFF112233,
    onAccentContainer: 0xFFFFFFFF,
    background: 0xFFFFFFFF,
    groupedBackground: 0xFFFFFFFF,
    surface: 0xFFFFFFFF,
    surfaceVariant: 0xFFFFFFFF,
    label: 0xFF000000,
    secondaryLabel: 0xFF000000,
    separator: 0xFF000000,
    error: 0xFFFF0000,
  );
}

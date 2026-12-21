import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import 'catalog_model.dart';

/// Live state of one demo.
///
/// Each option is declared where the demo uses it: [flag] and [choice] return
/// the current value and add the native row that changes it.
class Demo {
  /// Creates the state. [_changed] rebuilds the page.
  Demo(this._changed);

  final VoidCallback _changed;
  final Map<String, Object?> _values = <String, Object?>{};
  String _event = 'None yet';

  /// Option rows by group title, rebuilt with every frame.
  final Map<String, List<NativeListRow>> options =
      <String, List<NativeListRow>>{};
  String _group = 'Options';

  /// Context of the page being built.
  late BuildContext context;

  /// The app model.
  CatalogModel get model => CatalogScope.of(context);

  /// Platform colors.
  NativeColors get colors => NativeColors.of(context);

  /// Body text in the platform's style.
  TextStyle get bodyStyle => NativeTypography.of(context, NativeTextRole.body);

  /// Starts a build in [context].
  void begin(BuildContext context) {
    this.context = context;
    options.clear();
    _group = 'Options';
  }

  /// Puts the following options under [title].
  void group(String title) => _group = title;

  /// Adds [row] to the current option group.
  void row(NativeListRow row) =>
      (options[_group] ??= <NativeListRow>[]).add(row);

  /// Current value of [key], or [initial].
  T value<T>(String key, T initial) =>
      _values.containsKey(key) ? _values[key] as T : initial;

  /// Changes [key] and rebuilds.
  void set(String key, Object? value) {
    _values[key] = value;
    _changed();
  }

  /// On/off option.
  bool flag(String title, {bool initial = false, String? subtitle}) {
    final current = value(title, initial);
    row(
      NativeListRow(
        title: title,
        subtitle: subtitle,
        accessory: NativeListAccessory.toggle,
        value: current,
        onChanged: (v) => set(title, v),
      ),
    );
    return current;
  }

  /// Option with several [values], opened in a sheet.
  T choice<T>(
    String title,
    List<T> values, {
    T? initial,
    String Function(T value)? label,
  }) {
    final current = value<T>(title, initial ?? values.first);
    final name = label ?? (T v) => v is Enum ? v.name : '$v';
    row(
      choiceRow<T>(
        context,
        title: title,
        values: values,
        current: current,
        label: name,
        onPick: (v) => set(title, v),
      ),
    );
    return current;
  }

  /// Number option.
  double size(String title, List<double> values, {double? initial}) =>
      choice(title, values, initial: initial, label: (v) => '${v.round()}');

  /// Shows the last [event] as a row.
  void eventRow() =>
      row(NativeListRow(title: 'Last action', trailingText: _event));

  /// Records what the user did.
  void event(String name) {
    _event = name;
    _changed();
  }
}

/// Row that opens [values] in a sheet with a checkmark at [current].
NativeListRow choiceRow<T>(
  BuildContext context, {
  required String title,
  required List<T> values,
  required T current,
  required String Function(T value) label,
  required ValueChanged<T> onPick,
  NativeIconToken? icon,
}) => NativeListRow(
  title: title,
  icon: icon,
  trailingText: label(current),
  accessory: NativeListAccessory.disclosure,
  onTap: () => showNativeBottomSheet<void>(
    context: context,
    builder: (context) => ListView(
      shrinkWrap: true,
      padding: EdgeInsets.only(
        bottom: 16 + MediaQuery.paddingOf(context).bottom,
      ),
      children: <Widget>[
        NativeSection(
          header: title,
          testId: 'choices',
          rows: <NativeListRow>[
            for (final value in values)
              NativeListRow(
                title: label(value),
                accessory: NativeListAccessory.checkmark,
                value: value == current,
                onTap: () {
                  Navigator.of(context).pop();
                  onPick(value);
                },
              ),
          ],
        ),
      ],
    ),
  ),
);

/// Colorful background that shows what glass does.
class Backdrop extends StatelessWidget {
  /// Creates a backdrop around [child].
  const Backdrop({super.key, required this.child});

  /// The demo.
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Color(0xFF2563EB),
          Color(0xFF7C3AED),
          Color(0xFFEC4899),
        ],
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Center(child: child),
    ),
  );
}

import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import '../catalog_entry.dart';

/// Text fields.
final List<CatalogEntry> textInputEntries = <CatalogEntry>[
  CatalogEntry(
    id: 'text_field',
    title: 'Text Field',
    icon: NativeIconToken.edit,
    summary: 'One line of text, with validation and the right keyboard.',
    ios: 'SwiftUI TextField or SecureField',
    android: 'Compose OutlinedTextField or TextField',
    keywords: 'password input form keyboard',
    code: '''NativeTextField(
  value: email,
  onChanged: (v) => setState(() => email = v),
  label: 'Email',
  keyboardType: NativeKeyboardType.email,
  errorText: valid ? null : 'Enter an email address',
)''',
    demo: (d) {
      final text = d.value('text', '');
      final limited = d.flag('At most 12 characters');
      final field = NativeTextField(
        value: text,
        onChanged: (v) => d.set('text', v),
        onSubmitted: (v) => d.event('Submitted ${v.length} characters'),
        label: 'Name',
        placeholder: 'Ada Lovelace',
        helperText: limited ? '${text.length} of 12' : null,
        errorText: d.flag('Error') ? 'This name is taken' : null,
        leadingIcon: d.flag('Icon', initial: true)
            ? NativeIconToken.person
            : null,
        secure: d.flag('Hide the text'),
        maxLength: limited ? 12 : null,
        style: d.choice('Style', NativeTextFieldStyle.values),
        keyboardType: d.choice('Keyboard', NativeKeyboardType.values),
        inputAction: d.choice('Return key', NativeInputAction.values),
        testId: 'demo_text_field',
      );
      d
        ..row(
          NativeListRow(
            title: 'Clear from Dart',
            onTap: () => d.set('text', ''),
          ),
        )
        ..eventRow();
      return field;
    },
  ),
  CatalogEntry(
    id: 'search_bar',
    title: 'Search Bar',
    icon: NativeIconToken.search,
    summary: 'Text input for searching, with a clear button.',
    ios: 'Capsule field with the system search look',
    android: 'Compose TextField with the Material 3 search bar shape',
    code: '''NativeSearchBar(
  value: query,
  placeholder: 'Search mail',
  onChanged: (v) => setState(() => query = v),
)''',
    demo: (d) {
      final field = NativeSearchBar(
        value: d.value('text', ''),
        placeholder: 'Search mail',
        onChanged: (v) => d.set('text', v),
        onSubmitted: (v) => d.event('Searched'),
      );
      d.eventRow();
      return field;
    },
  ),
  CatalogEntry(
    id: 'text_editor',
    title: 'Text Editor',
    icon: NativeIconToken.list,
    summary: 'Several lines of text. It grows as the user types.',
    ios: 'SwiftUI TextField with a vertical axis',
    android: 'Compose multi-line OutlinedTextField',
    keywords: 'multiline textarea',
    code: '''NativeTextEditor(
  value: note,
  label: 'Note',
  minLines: 3,
  maxLines: 8,
  onChanged: (v) => setState(() => note = v),
)''',
    demo: (d) => NativeTextEditor(
      value: d.value('text', 'Remember to water the plants.'),
      label: 'Note',
      minLines: d.choice('Lines at least', <int>[3, 5, 1]),
      onChanged: (v) => d.set('text', v),
    ),
  ),
];

const List<NativeOption<String>> _sizes = <NativeOption<String>>[
  NativeOption<String>(value: 'S', label: 'Small'),
  NativeOption<String>(value: 'M', label: 'Medium'),
  NativeOption<String>(value: 'L', label: 'Large'),
];

/// Switches, sliders, pickers, and chips.
final List<CatalogEntry> selectionEntries = <CatalogEntry>[
  CatalogEntry(
    id: 'switch',
    title: 'Switch',
    icon: NativeIconToken.check,
    summary: 'Turns one setting on or off at once.',
    ios: 'SwiftUI Toggle',
    android: 'Compose Switch, with an optional thumb icon',
    keywords: 'toggle',
    code: '''NativeSwitch(
  value: wifi,
  onChanged: (v) => setState(() => wifi = v),
)''',
    demo: (d) => NativeSwitch(
      value: d.value('on', true),
      semanticLabel: 'Wi-Fi',
      onChanged: d.flag('Enabled', initial: true)
          ? (v) => d.set('on', v)
          : null,
      android: !isIos && d.flag('Thumb icon')
          ? const NativeSwitchAndroidOptions(thumbIcon: NativeIconToken.check)
          : null,
      color: d.flag('Pink') ? const Color(0xFFE91E63) : null,
      testId: 'demo_switch',
    ),
  ),
  CatalogEntry(
    id: 'checkbox',
    title: 'Checkbox',
    icon: NativeIconToken.checkCircle,
    summary: 'Selects items in a form. Can also show a mixed state.',
    ios: 'SwiftUI button with checkbox symbols',
    android: 'Compose TriStateCheckbox',
    keywords: 'tristate',
    code: '''NativeCheckbox(
  value: accepted,
  label: 'I agree',
  onChanged: (v) => setState(() => accepted = v),
)''',
    demo: (d) => NativeCheckbox(
      value: d.value<bool?>('on', false),
      tristate: d.flag('Three states') || d.value<bool?>('on', false) == null,
      label: d.flag('Label', initial: true) ? 'I agree' : null,
      semanticLabel: 'I agree',
      onChanged: (v) => d.set('on', v),
    ),
  ),
  CatalogEntry(
    id: 'radio',
    title: 'Radio Group',
    icon: NativeIconToken.list,
    summary: 'Picks one of a few options that are all visible.',
    ios: 'SwiftUI rows with radio symbols',
    android: 'Compose RadioButton rows in a selectable group',
    code: '''NativeRadioGroup<String>(
  value: size,
  options: const [
    NativeOption(value: 'S', label: 'Small'),
    NativeOption(value: 'M', label: 'Medium'),
  ],
  onChanged: (v) => setState(() => size = v),
)''',
    demo: (d) => NativeRadioGroup<String>(
      value: d.value('size', 'M'),
      label: 'Size',
      options: _sizes,
      onChanged: (v) => d.set('size', v),
    ),
  ),
  CatalogEntry(
    id: 'segmented',
    title: 'Segmented Control',
    icon: NativeIconToken.menu,
    summary: 'Picks one of two to five short options.',
    ios: 'SwiftUI segmented Picker',
    android: 'Compose connected ToggleButtons',
    code: '''NativeSegmentedControl<String>(
  value: size,
  options: sizes,
  onChanged: (v) => setState(() => size = v),
)''',
    demo: (d) => NativeSegmentedControl<String>(
      value: d.value('size', 'M'),
      options: _sizes,
      onChanged: (v) => d.set('size', v),
    ),
  ),
  CatalogEntry(
    id: 'picker',
    title: 'Picker',
    icon: NativeIconToken.chevronDown,
    summary: 'Picks one option from a list.',
    ios: 'SwiftUI Picker with the menu or wheel style',
    android: 'Compose ExposedDropdownMenuBox; Android has no wheel',
    iosCode: '''NativePicker<int>(
  label: 'Minutes',
  value: minutes,
  options: options,
  ios: const NativePickerIosOptions(wheel: true),
  onChanged: (v) => setState(() => minutes = v),
)''',
    keywords: 'dropdown select wheel',
    code: '''NativePicker<int>(
  label: 'Minutes',
  value: minutes,
  options: options,
  onChanged: (v) => setState(() => minutes = v),
)''',
    demo: (d) => NativePicker<int>(
      label: 'Minutes',
      value: d.value('minutes', 15),
      ios: isIos ? NativePickerIosOptions(wheel: d.flag('Wheel')) : null,
      options: <NativeOption<int>>[
        for (var i = 5; i <= 60; i += 5)
          NativeOption<int>(value: i, label: '$i min'),
      ],
      onChanged: (v) => d.set('minutes', v),
    ),
  ),
  CatalogEntry(
    id: 'slider',
    title: 'Slider',
    icon: NativeIconToken.settings,
    summary: 'Picks a value from a range, freely or in steps.',
    ios: 'SwiftUI Slider',
    android: 'Compose Slider',
    code: '''NativeSlider(
  value: volume,
  max: 100,
  divisions: 10,
  onChanged: (v) => setState(() => volume = v),
)''',
    demo: (d) {
      final value = d.value('value', 40.0);
      final slider = NativeSlider(
        value: value,
        max: 100,
        divisions: d.flag('Steps of 10') ? 10 : null,
        minIcon: d.flag('Icons') ? NativeIconToken.face : null,
        maxIcon: d.value('Icons', false) ? NativeIconToken.star : null,
        semanticLabel: 'Volume',
        onChanged: (v) => d.set('value', v),
        onChangeEnd: (v) => d.event('Stopped at ${v.round()}'),
        testId: 'demo_slider',
      );
      d
        ..row(NativeListRow(title: 'Value', trailingText: '${value.round()}'))
        ..eventRow();
      return slider;
    },
  ),
  CatalogEntry(
    id: 'range_slider',
    title: 'Range Slider',
    icon: NativeIconToken.settings,
    summary: 'Picks the two ends of a range.',
    ios: 'SwiftUI track with two thumbs. iOS has no system control for this.',
    android: 'Compose RangeSlider',
    code: '''NativeRangeSlider(
  values: price,
  max: 500,
  onChanged: (v) => setState(() => price = v),
)''',
    demo: (d) {
      final range = d.value<NativeRange>('range', (start: 20, end: 70));
      d.row(
        NativeListRow(
          title: 'Range',
          trailingText: '${range.start.round()} – ${range.end.round()}',
        ),
      );
      return NativeRangeSlider(
        values: range,
        max: 100,
        divisions: d.flag('Steps of 10') ? 10 : null,
        onChanged: (v) => d.set('range', v),
      );
    },
  ),
  CatalogEntry(
    id: 'stepper',
    title: 'Stepper',
    icon: NativeIconToken.add,
    summary: 'Changes a number in small steps.',
    ios: 'SwiftUI Stepper',
    android: 'Compose tonal icon buttons around the value',
    code: '''NativeStepper(
  label: 'Guests',
  value: guests,
  max: 10,
  onChanged: (v) => setState(() => guests = v),
)''',
    demo: (d) => NativeStepper(
      label: 'Guests',
      value: d.value('guests', 2.0),
      min: 1,
      max: 10,
      onChanged: (v) => d.set('guests', v),
    ),
  ),
  CatalogEntry(
    id: 'date_picker',
    title: 'Date Picker',
    icon: NativeIconToken.calendar,
    summary: 'Picks a day, and a time if you want.',
    ios: 'SwiftUI DatePicker: compact, graphical, or wheels',
    android: 'Compose DatePicker, in a dialog or inline',
    keywords: 'calendar',
    code: '''NativeDatePicker(
  label: 'Departure',
  value: departure,
  onChanged: (v) => setState(() => departure = v),
)''',
    demo: (d) => NativeDatePicker(
      label: 'Departure',
      value: d.value('date', DateTime(2027, 3, 14, 9, 30)),
      style: d.choice('Style', NativeDatePickerStyle.values),
      includeTime: d.flag('With time'),
      ios: isIos ? NativeDatePickerIosOptions(wheel: d.flag('Wheels')) : null,
      android: isIos
          ? null
          : NativeDatePickerAndroidOptions(textInput: d.flag('Text input')),
      onChanged: (v) => d.set('date', v),
    ),
  ),
  CatalogEntry(
    id: 'date_range',
    title: 'Date Range Picker',
    icon: NativeIconToken.calendar,
    summary: 'Picks a first and a last day.',
    ios: 'Two SwiftUI DatePickers. iOS has no range control.',
    android: 'Compose DateRangePicker',
    code: '''NativeDateRangePicker(
  label: 'Trip',
  value: trip,
  onChanged: (v) => setState(() => trip = v),
)''',
    demo: (d) => NativeDateRangePicker(
      label: 'Trip',
      value: d.value<NativeDateRange?>('range', (
        start: DateTime(2027, 3, 14),
        end: DateTime(2027, 3, 18),
      )),
      onChanged: (v) => d.set('range', v),
    ),
  ),
  CatalogEntry(
    id: 'time_picker',
    title: 'Time Picker',
    icon: NativeIconToken.refresh,
    summary: 'Picks a time of day.',
    ios: 'SwiftUI DatePicker with hours and minutes',
    android: 'Compose TimePicker or TimeInput',
    keywords: 'clock',
    code: '''NativeTimePicker(
  label: 'Alarm',
  value: (hour: 7, minute: 30),
  onChanged: (v) => setState(() => alarm = v),
)''',
    demo: (d) => NativeTimePicker(
      label: 'Alarm',
      value: d.value<NativeTime>('time', (hour: 7, minute: 30)),
      style: d.choice('Style', NativeDatePickerStyle.values),
      ios: isIos ? NativeDatePickerIosOptions(wheel: d.flag('Wheels')) : null,
      android: isIos
          ? null
          : NativeDatePickerAndroidOptions(textInput: d.flag('Text input')),
      onChanged: (v) => d.set('time', v),
    ),
  ),
  CatalogEntry(
    id: 'chip',
    title: 'Chip',
    icon: NativeIconToken.star,
    summary: 'Small elements for filters, tags, and suggestions.',
    ios: 'SwiftUI capsule buttons. iOS has no system chip.',
    android: 'Compose AssistChip, FilterChip, InputChip, SuggestionChip',
    keywords: 'tag filter',
    code: '''NativeChip(
  label: 'Vegetarian',
  kind: NativeChipKind.filter,
  selected: vegetarian,
  onPressed: () => setState(() => vegetarian = !vegetarian),
)''',
    demo: (d) {
      final android = isIos
          ? null
          : NativeChipAndroidOptions(elevated: d.flag('Elevated'));
      d.eventRow();
      final selected = d.value('selected', true);
      final removed = d.value('removed', false);
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: <Widget>[
          NativeChip(
            label: 'Directions',
            icon: NativeIconToken.location,
            android: android,
            onPressed: () => d.event('Directions'),
          ),
          NativeChip(
            label: 'Vegetarian',
            kind: NativeChipKind.filter,
            selected: selected,
            android: android,
            onPressed: () => d.set('selected', !selected),
          ),
          if (!removed)
            NativeChip(
              label: 'Ada',
              kind: NativeChipKind.input,
              icon: NativeIconToken.person,
              onPressed: () => d.event('Ada'),
              onRemoved: () => d.set('removed', true),
            ),
          NativeChip(
            label: 'Sounds good',
            kind: NativeChipKind.suggestion,
            android: android,
            onPressed: () => d.event('Sounds good'),
          ),
        ],
      );
    },
  ),
];

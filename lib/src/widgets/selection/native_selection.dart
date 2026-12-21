import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../tokens/native_bar_items.dart';
import '../../tokens/native_tokens.dart';
import '../native_platform_options.dart';

abstract class _NativeToggle extends NativeComponentWidget {
  const _NativeToggle({super.key, super.testId, super.policy});

  Widget _build({
    required WireToggleKind kind,
    required bool? value,
    required ValueChanged<bool?>? onChanged,
    required Size estimate,
    bool tristate = false,
    String? label,
    NativeIconToken? icon,
    Color? color,
    String? semanticLabel,
  }) => host(
    componentId: NativeComponentIds.toggle,
    semanticLabel: semanticLabel,
    props: WireToggleProps(
      kind: kind,
      value: value,
      tristate: tristate,
      label: label,
      icon: wireIcon(icon),
      tintArgb: color?.toARGB32(),
    ),
    controlled: true,
    passive: false,
    onEvent: onChanged == null
        ? null
        : (payload) {
            if (payload is WireToggledEvent) onChanged(payload.value);
          },
    estimateSize: (_) => estimate,
    fallback: (_) => fallbackTap(
      semanticLabel ?? label ?? '',
      checked: value ?? false,
      onTap: onChanged == null ? null : () => onChanged(!(value ?? false)),
    ),
  );
}

/// On/off switch: SwiftUI `Toggle`, Material 3 `Switch`.
class NativeSwitch extends _NativeToggle {
  /// Creates a switch. A null [onChanged] disables it.
  const NativeSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.android,
    this.color,
    this.semanticLabel,
    super.testId,
    super.policy,
  });

  /// Current value, owned by the app.
  final bool value;

  /// Called with the requested value.
  final ValueChanged<bool>? onChanged;

  /// Thumb icon on Android.
  final NativeSwitchAndroidOptions? android;

  /// Color while on.
  final Color? color;

  /// Accessibility label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _build(
    kind: WireToggleKind.toggle,
    value: value,
    onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
    icon: isAndroidTarget ? android?.thumbIcon : null,
    color: color,
    semanticLabel: semanticLabel,
    estimate: const Size(64, 48),
  );
}

/// Checkbox with an optional label. iOS has no system checkbox, so it draws a
/// checkmark symbol button there.
class NativeCheckbox extends _NativeToggle {
  /// Creates a checkbox. A null [onChanged] disables it.
  const NativeCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.tristate = false,
    this.label,
    this.color,
    this.semanticLabel,
    super.testId,
    super.policy,
  }) : assert(tristate || value != null, 'A null value requires tristate.');

  /// Current value. Null means mixed and requires [tristate].
  final bool? value;

  /// Called with the requested value.
  final ValueChanged<bool?>? onChanged;

  /// Whether tapping cycles through unchecked, checked, and mixed.
  final bool tristate;

  /// Text beside the box; part of the touch target.
  final String? label;

  /// Color while checked.
  final Color? color;

  /// Accessibility label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => _build(
    kind: WireToggleKind.checkbox,
    value: value,
    onChanged: onChanged,
    tristate: tristate,
    label: label,
    color: color,
    semanticLabel: semanticLabel,
    estimate: Size(48 + (label?.length ?? 0) * 8.5, 48),
  );
}

/// Button that stays pressed: SwiftUI `.toggleStyle(.button)`, Material 3
/// Expressive `ToggleButton` with shape morphing.
class NativeToggleButton extends _NativeToggle {
  /// Creates a toggle button. A null [onChanged] disables it.
  const NativeToggleButton({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.icon,
    this.color,
    super.testId,
    super.policy,
  });

  /// Whether the button is on.
  final bool value;

  /// Called with the requested value.
  final ValueChanged<bool>? onChanged;

  /// Button text.
  final String label;

  /// Leading icon.
  final NativeIconToken? icon;

  /// Color while on.
  final Color? color;

  @override
  Widget build(BuildContext context) => _build(
    kind: WireToggleKind.button,
    value: value,
    onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
    label: label,
    icon: icon,
    color: color,
    estimate: Size(48 + label.length * 9.0, 48),
  );
}

/// Purpose of a [NativeChip].
enum NativeChipKind {
  /// Starts an action.
  assist,

  /// Turns a filter on or off.
  filter,

  /// Shows something the user entered, optionally removable.
  input,

  /// Offers a suggestion.
  suggestion,
}

/// Compact element: Material 3 chips on Android, capsule buttons on iOS.
class NativeChip extends NativeComponentWidget {
  /// Creates a chip.
  const NativeChip({
    super.key,
    required this.label,
    this.kind = NativeChipKind.assist,
    this.icon,
    this.selected = false,
    this.android,
    this.color,
    this.onPressed,
    this.onRemoved,
    super.testId,
    super.policy,
  });

  /// Chip text.
  final String label;

  /// Purpose.
  final NativeChipKind kind;

  /// Leading icon.
  final NativeIconToken? icon;

  /// Whether a filter or input chip is selected.
  final bool selected;

  /// Raised style on Android.
  final NativeChipAndroidOptions? android;

  /// Tint.
  final Color? color;

  /// Called when tapped.
  final VoidCallback? onPressed;

  /// Shows a remove button on input chips.
  final VoidCallback? onRemoved;

  @override
  Widget build(BuildContext context) => host(
    componentId: NativeComponentIds.chip,
    props: WireChipProps(
      kind: WireChipKind.values.byName(kind.name),
      label: label,
      icon: wireIcon(icon),
      selected: selected,
      removable: onRemoved != null,
      elevated: isAndroidTarget && (android?.elevated ?? false),
      tintArgb: color?.toARGB32(),
    ),
    passive: false,
    onEvent: onPressed == null && onRemoved == null
        ? null
        : (payload) {
            if (payload is! WireItemPressedEvent) return;
            (payload.index == -1 ? onRemoved : onPressed)?.call();
          },
    estimateSize: (scale) =>
        Size((label.length * 8.5 + (icon == null ? 32 : 56)) * scale, 48),
    fallback: (_) => fallbackTap(
      label,
      checked: kind == NativeChipKind.filter ? selected : null,
      onTap: onPressed,
    ),
  );
}

/// One choice of a picker, radio group, or segmented control.
@immutable
class NativeOption<T> {
  /// Creates an option.
  const NativeOption({
    required this.value,
    required this.label,
    this.icon,
    this.enabled = true,
  });

  /// Value reported when chosen. Values must be unique.
  final T value;

  /// Visible text.
  final String label;

  /// Optional icon.
  final NativeIconToken? icon;

  /// Whether it can be chosen.
  final bool enabled;
}

/// Presentation of a [NativePicker].
enum NativePickerStyle {
  /// Button that opens a menu (`.menu`, exposed dropdown).
  menu,

  /// Connected segments.
  segmented,

  /// Radio buttons.
  radio,
}

/// Single choice from a list of options.
class NativePicker<T> extends NativeComponentWidget {
  /// Creates a picker. A null [onChanged] disables it.
  const NativePicker({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.label,
    this.style = NativePickerStyle.menu,
    this.ios,
    super.testId,
    super.policy,
  });

  /// Available choices.
  final List<NativeOption<T>> options;

  /// Chosen value, owned by the app. Null or unknown means nothing is chosen.
  final T? value;

  /// Called with the requested value.
  final ValueChanged<T>? onChanged;

  /// Field label.
  final String? label;

  /// Presentation.
  final NativePickerStyle style;

  /// The wheel on iOS.
  final NativePickerIosOptions? ios;

  @override
  Widget build(BuildContext context) {
    final selected = options.indexWhere((o) => o.value == value);
    final wheel = isIosTarget && (ios?.wheel ?? false);
    return host(
      componentId: NativeComponentIds.picker,
      props: WirePickerProps(
        kind: wheel
            ? WirePickerKind.wheel
            : WirePickerKind.values.byName(style.name),
        label: label,
        selectedIndex: selected,
        options: <WireItem>[
          for (final option in options)
            wireDestination(
              NativeNavigationDestination(
                label: option.label,
                icon: option.icon,
                enabled: option.enabled,
              ),
            ),
        ],
      ),
      controlled: true,
      passive: false,
      eager: wheel,
      onEvent: onChanged == null
          ? null
          : (payload) {
              if (payload is! WireItemPressedEvent) return;
              final index = payload.index;
              if (index < 0 || index >= options.length) return;
              if (options[index].enabled) onChanged!(options[index].value);
            },
      fillWidth: wheel || style != NativePickerStyle.menu,
      stretchWidth: true,
      estimateSize: (scale) => wheel
          ? const Size(320, 200)
          : switch (style) {
              NativePickerStyle.menu => const Size(200, 56),
              NativePickerStyle.segmented => const Size(320, 48),
              NativePickerStyle.radio => Size(320, options.length * 48 * scale),
            },
      fallback: (_) => fallbackItems(
        labels: options.map((o) => o.label).toList(),
        selectedIndex: selected,
        onTap: (i) => onChanged?.call(options[i].value),
      ),
    );
  }
}

/// Radio buttons: Material 3 `RadioButton` rows, checkmark rows on iOS.
class NativeRadioGroup<T> extends NativePicker<T> {
  /// Creates a radio group.
  const NativeRadioGroup({
    super.key,
    required super.options,
    required super.value,
    required super.onChanged,
    super.label,
    super.testId,
    super.policy,
  }) : super(style: NativePickerStyle.radio);
}

/// Segments: SwiftUI segmented `Picker`, Material 3 connected button group.
class NativeSegmentedControl<T> extends NativePicker<T> {
  /// Creates a segmented control.
  const NativeSegmentedControl({
    super.key,
    required super.options,
    required super.value,
    required super.onChanged,
    super.testId,
    super.policy,
  }) : super(style: NativePickerStyle.segmented);
}

abstract class _NativeRange extends NativeComponentWidget {
  const _NativeRange({
    super.key,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.color,
    this.minIcon,
    this.maxIcon,
    this.semanticLabel,
    super.testId,
    super.policy,
  }) : assert(min < max, 'min must be less than max.');

  /// Lowest value.
  final double min;

  /// Highest value.
  final double max;

  /// Number of equal steps; 0 is continuous.
  final int? divisions;

  /// Active track color.
  final Color? color;

  /// Icon at the low end.
  final NativeIconToken? minIcon;

  /// Icon at the high end.
  final NativeIconToken? maxIcon;

  /// Accessibility label.
  final String? semanticLabel;

  Widget _build({
    required double start,
    double? end,
    required void Function(WireRangeEvent event)? onEvent,
  }) => host(
    componentId: NativeComponentIds.slider,
    semanticLabel: semanticLabel,
    props: WireSliderProps(
      start: start.clamp(min, max),
      end: end?.clamp(min, max),
      min: min,
      max: max,
      steps: divisions ?? 0,
      tintArgb: color?.toARGB32(),
      minIcon: wireIcon(minIcon),
      maxIcon: wireIcon(maxIcon),
    ),
    controlled: true,
    passive: false,
    gestures: horizontalDragGestures,
    onEvent: onEvent == null
        ? null
        : (payload) {
            if (payload is WireRangeEvent) onEvent(payload);
          },
    fillWidth: true,
    estimateSize: (_) => const Size(320, 48),
    fallback: (_) => Text(
      '${start.toStringAsFixed(2)}'
      '${end == null ? '' : ' to ${end.toStringAsFixed(2)}'}',
    ),
  );
}

/// Slider with one thumb: SwiftUI `Slider`, Material 3 `Slider`.
class NativeSlider extends _NativeRange {
  /// Creates a slider. A null [onChanged] disables it.
  const NativeSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    super.min,
    super.max,
    super.divisions,
    super.color,
    super.minIcon,
    super.maxIcon,
    super.semanticLabel,
    super.testId,
    super.policy,
  });

  /// Current value, owned by the app.
  final double value;

  /// Called while dragging.
  final ValueChanged<double>? onChanged;

  /// Called when a drag starts.
  final ValueChanged<double>? onChangeStart;

  /// Called when a drag ends.
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) => _build(
    start: value,
    onEvent: onChanged == null
        ? null
        : (event) => switch (event.phase) {
            WireChangePhase.start => onChangeStart?.call(event.start),
            WireChangePhase.change => onChanged!(event.start),
            WireChangePhase.end => onChangeEnd?.call(event.start),
          },
  );
}

/// Start and end of a [NativeRangeSlider].
typedef NativeRange = ({double start, double end});

/// Slider with two thumbs: Material 3 `RangeSlider`. iOS has no system range
/// slider, so it draws one in SwiftUI.
class NativeRangeSlider extends _NativeRange {
  /// Creates a range slider. A null [onChanged] disables it.
  const NativeRangeSlider({
    super.key,
    required this.values,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    super.min,
    super.max,
    super.divisions,
    super.color,
    super.semanticLabel,
    super.testId,
    super.policy,
  });

  /// Current range, owned by the app.
  final NativeRange values;

  /// Called while dragging.
  final ValueChanged<NativeRange>? onChanged;

  /// Called when a drag starts.
  final ValueChanged<NativeRange>? onChangeStart;

  /// Called when a drag ends.
  final ValueChanged<NativeRange>? onChangeEnd;

  @override
  Widget build(BuildContext context) => _build(
    start: values.start,
    end: values.end,
    onEvent: onChanged == null
        ? null
        : (event) {
            final range = (start: event.start, end: event.end ?? values.end);
            switch (event.phase) {
              case WireChangePhase.start:
                onChangeStart?.call(range);
              case WireChangePhase.change:
                onChanged!(range);
              case WireChangePhase.end:
                onChangeEnd?.call(range);
            }
          },
  );
}

/// Increment and decrement buttons: SwiftUI `Stepper`, icon buttons on Android.
class NativeStepper extends NativeComponentWidget {
  /// Creates a stepper. A null [onChanged] disables it.
  const NativeStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.label,
    this.valueText,
    super.testId,
    super.policy,
  }) : assert(min < max && step > 0, 'Need min < max and a positive step.');

  /// Current value, owned by the app.
  final double value;

  /// Called with the requested value.
  final ValueChanged<double>? onChanged;

  /// Lowest value.
  final double min;

  /// Highest value.
  final double max;

  /// Change per tap.
  final double step;

  /// Text before the buttons.
  final String? label;

  /// Text for [value]; a plain number when null.
  final String? valueText;

  @override
  Widget build(BuildContext context) {
    final text =
        valueText ??
        (value == value.roundToDouble() ? '${value.round()}' : '$value');
    return host(
      componentId: NativeComponentIds.stepper,
      props: WireStepperProps(
        value: value.clamp(min, max),
        min: min,
        max: max,
        step: step,
        label: label,
        valueText: text,
      ),
      controlled: true,
      passive: false,
      onEvent: onChanged == null
          ? null
          : (payload) {
              if (payload is WireRangeEvent) onChanged!(payload.start);
            },
      fillWidth: label != null,
      estimateSize: (_) => Size(label == null ? 150 : 320, 48),
      fallback: (_) => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          fallbackTap(
            '-',
            onTap: () => onChanged?.call((value - step).clamp(min, max)),
          ),
          Text('${label ?? ''} $text'),
          fallbackTap(
            '+',
            onTap: () => onChanged?.call((value + step).clamp(min, max)),
          ),
        ],
      ),
    );
  }
}

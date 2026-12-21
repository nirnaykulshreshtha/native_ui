import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../native_platform_options.dart';

/// Presentation of a date or time picker.
enum NativeDatePickerStyle {
  /// Field that opens the picker (`.compact`, `DatePickerDialog`).
  compact,

  /// Full calendar or clock in place (`.graphical`, `DatePicker`).
  inline,
}

// The bridge carries wall-clock values, so both sides ignore time zones.
int _encode(DateTime d) => DateTime.utc(
  d.year,
  d.month,
  d.day,
  d.hour,
  d.minute,
).millisecondsSinceEpoch;

DateTime _decode(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  return DateTime(d.year, d.month, d.day, d.hour, d.minute);
}

abstract class _NativeDate extends NativeComponentWidget {
  const _NativeDate({
    super.key,
    this.firstDate,
    this.lastDate,
    this.label,
    this.style = NativeDatePickerStyle.compact,
    this.ios,
    this.android,
    super.testId,
    super.policy,
  });

  /// Earliest date; January 1, 1900 when null.
  final DateTime? firstDate;

  /// Latest date; December 31, 2100 when null.
  final DateTime? lastDate;

  /// Field label.
  final String? label;

  /// Presentation.
  final NativeDatePickerStyle style;

  /// Wheels on iOS.
  final NativeDatePickerIosOptions? ios;

  /// Text input on Android.
  final NativeDatePickerAndroidOptions? android;

  Widget _build(
    BuildContext context, {
    required WireDateKind kind,
    required DateTime? start,
    DateTime? end,
    required void Function(WireDateEvent event)? onEvent,
  }) {
    // The wire's wheel display is wheels on iOS and text input on Android.
    final wheel = isIosTarget
        ? ios?.wheel ?? false
        : isAndroidTarget && (android?.textInput ?? false);
    final inline = !wheel && style == NativeDatePickerStyle.inline;
    return host(
      componentId: NativeComponentIds.datePicker,
      props: WireDateProps(
        kind: kind,
        display: wheel
            ? WireDateDisplay.wheel
            : WireDateDisplay.values.byName(style.name),
        startMs: start == null ? null : _encode(start),
        endMs: end == null ? null : _encode(end),
        minMs: _encode(firstDate ?? DateTime(1900)),
        maxMs: _encode(lastDate ?? DateTime(2100, 12, 31, 23, 59)),
        label: label,
        use24Hour: MediaQuery.alwaysUse24HourFormatOf(context),
      ),
      controlled: true,
      passive: false,
      eager: wheel && isIosTarget,
      onEvent: onEvent == null
          ? null
          : (payload) {
              if (payload is WireDateEvent) onEvent(payload);
            },
      fillWidth: true,
      estimateSize: (_) => Size(
        340,
        inline
            ? 400
            : wheel && isIosTarget
            ? 216
            : 56,
      ),
      fallback: (_) => Text('${label ?? ''} ${start ?? ''} ${end ?? ''}'),
    );
  }
}

/// Date, or date and time: SwiftUI `DatePicker`, Material 3 `DatePicker`.
class NativeDatePicker extends _NativeDate {
  /// Creates a date picker. A null [onChanged] disables it.
  const NativeDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.includeTime = false,
    super.firstDate,
    super.lastDate,
    super.label,
    super.style,
    super.ios,
    super.android,
    super.testId,
    super.policy,
  });

  /// Chosen date in local wall-clock time.
  final DateTime value;

  /// Called with the requested date.
  final ValueChanged<DateTime>? onChanged;

  /// Whether to also choose a time. On Android this needs the compact style.
  final bool includeTime;

  @override
  Widget build(BuildContext context) => _build(
    context,
    kind: includeTime ? WireDateKind.dateTime : WireDateKind.date,
    start: value,
    onEvent: onChanged == null
        ? null
        : (event) {
            if (event.startMs != null) onChanged!(_decode(event.startMs!));
          },
  );
}

/// Start and end dates of a [NativeDateRangePicker].
typedef NativeDateRange = ({DateTime start, DateTime end});

/// Date range: Material 3 `DateRangePicker`, two date pickers on iOS.
class NativeDateRangePicker extends _NativeDate {
  /// Creates a range picker. A null [onChanged] disables it.
  const NativeDateRangePicker({
    super.key,
    required this.value,
    required this.onChanged,
    super.firstDate,
    super.lastDate,
    super.label,
    super.style,
    super.ios,
    super.android,
    super.testId,
    super.policy,
  });

  /// Chosen range, or null.
  final NativeDateRange? value;

  /// Called once both ends are chosen.
  final ValueChanged<NativeDateRange>? onChanged;

  @override
  Widget build(BuildContext context) => _build(
    context,
    kind: WireDateKind.range,
    start: value?.start,
    end: value?.end,
    onEvent: onChanged == null
        ? null
        : (event) {
            final (start, end) = (event.startMs, event.endMs);
            if (start == null || end == null) return;
            onChanged!((start: _decode(start), end: _decode(end)));
          },
  );
}

/// Time of day as hour and minute.
typedef NativeTime = ({int hour, int minute});

/// Time of day: SwiftUI `DatePicker` with hours and minutes, Material 3
/// `TimePicker`.
class NativeTimePicker extends _NativeDate {
  /// Creates a time picker. A null [onChanged] disables it.
  const NativeTimePicker({
    super.key,
    required this.value,
    required this.onChanged,
    super.label,
    super.style,
    super.ios,
    super.android,
    super.testId,
    super.policy,
  });

  /// Chosen time.
  final NativeTime value;

  /// Called with the requested time.
  final ValueChanged<NativeTime>? onChanged;

  @override
  Widget build(BuildContext context) => _build(
    context,
    kind: WireDateKind.time,
    start: DateTime(2000, 1, 1, value.hour, value.minute),
    onEvent: onChanged == null
        ? null
        : (event) {
            if (event.startMs == null) return;
            final date = _decode(event.startMs!);
            onChanged!((hour: date.hour, minute: date.minute));
          },
  );
}

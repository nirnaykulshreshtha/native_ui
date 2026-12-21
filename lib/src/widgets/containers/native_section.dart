import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../bridge/wire_mapper.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../tokens/native_tokens.dart';

/// Trailing accessory of a [NativeListRow].
enum NativeListAccessory {
  /// Nothing.
  none,

  /// Shows that the row opens something: a chevron on iOS. Android lists have
  /// no such mark, so the row only responds to the tap there.
  disclosure,

  /// Marks a chosen row while [NativeListRow.value] is true: a checkmark on
  /// iOS, a radio button on Android.
  checkmark,

  /// Native switch bound to [NativeListRow.value].
  toggle,
}

/// One row of a [NativeSection].
@immutable
class NativeListRow {
  /// Creates a row.
  const NativeListRow({
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.trailingText,
    this.accessory = NativeListAccessory.none,
    this.value = false,
    this.enabled = true,
    this.destructive = false,
    this.onTap,
    this.onChanged,
  });

  /// Primary text.
  final String title;

  /// Secondary text below [title].
  final String? subtitle;

  /// Leading icon.
  final NativeIconToken? icon;

  /// Leading icon color.
  final Color? iconColor;

  /// Secondary text at the trailing edge.
  final String? trailingText;

  /// Trailing accessory.
  final NativeListAccessory accessory;

  /// Switch or checkmark state, owned by the app.
  final bool value;

  /// Whether the row accepts interaction.
  final bool enabled;

  /// Whether the row is a destructive action.
  final bool destructive;

  /// Called when the row is tapped.
  final VoidCallback? onTap;

  /// Called with the requested value of a [NativeListAccessory.toggle] row.
  final ValueChanged<bool>? onChanged;
}

/// Grouped native list: an inset `UITableView` section on iOS, Material 3 list
/// items on Android.
///
/// All rows share one native view, so one section is far cheaper than many
/// separate native controls. It does not scroll; place it in a Flutter
/// scrollable.
class NativeSection extends NativeComponentWidget {
  /// Creates a section.
  const NativeSection({
    super.key,
    this.header,
    this.footer,
    required this.rows,
    this.inset = true,
    super.testId,
    super.policy,
    super.onDiagnostics,
  });

  /// Text above the rows.
  final String? header;

  /// Text below the rows.
  final String? footer;

  /// Rows, at most 200.
  final List<NativeListRow> rows;

  /// Whether rows sit in a rounded, inset group.
  final bool inset;

  void _onEvent(WireEventPayload payload) {
    switch (payload) {
      case WireItemPressedEvent(:final index)
          when index >= 0 && index < rows.length:
        if (rows[index].enabled) rows[index].onTap?.call();
      case WireItemToggledEvent(:final index, :final value)
          when index >= 0 && index < rows.length:
        if (rows[index].enabled) rows[index].onChanged?.call(value);
      default:
        break;
    }
  }

  /// Close to the native height, so the list barely moves once the view has
  /// measured itself.
  double _estimatedHeight(double scale) {
    final android = defaultTargetPlatform == TargetPlatform.android;
    // Android: Material 3 list item heights, header and footer with their
    // padding, and the gaps between segmented rows.
    final (double head, double foot, double one, double two) = android
        ? (44, 32, 56, 72)
        : (38, 32, 52, 64);
    final gaps = android && inset && rows.length > 1
        ? 2.0 * (rows.length - 1)
        : 0.0;
    return rows.fold<double>(
              (header == null ? 0 : head) + (footer == null ? 0 : foot),
              (sum, row) => sum + (row.subtitle == null ? one : two),
            ) *
            scale.clamp(1, 2) +
        gaps;
  }

  @override
  Widget build(BuildContext context) {
    return host(
      componentId: NativeComponentIds.listSection,
      props: WireListSectionProps(
        header: header,
        footer: footer,
        inset: inset,
        rows: <WireListRow>[
          for (final row in rows)
            WireListRow(
              title: row.title,
              subtitle: row.subtitle,
              icon: row.icon == null ? null : WireMapper.mapIcon(row.icon!),
              iconColorArgb: row.iconColor?.toARGB32(),
              trailingText: row.trailingText,
              accessory: WireListAccessory.values.byName(row.accessory.name),
              value: row.value,
              enabled:
                  row.enabled &&
                  (row.accessory != NativeListAccessory.toggle ||
                      row.onChanged != null),
              tappable: row.onTap != null,
              destructive: row.destructive,
            ),
        ],
      ),
      onEvent: _onEvent,
      controlled: true,
      fillWidth: true,
      estimateSize: (scale) => Size(360, _estimatedHeight(scale)),
      fallback: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (header != null) Text(header!),
          for (final row in rows)
            Semantics(
              button: row.onTap != null,
              toggled: row.accessory == NativeListAccessory.toggle
                  ? row.value
                  : null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: !row.enabled
                    ? null
                    : row.accessory == NativeListAccessory.toggle
                    ? () => row.onChanged?.call(!row.value)
                    : row.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(row.title),
                            if (row.subtitle != null) Text(row.subtitle!),
                          ],
                        ),
                      ),
                      if (row.trailingText != null) Text(row.trailingText!),
                    ],
                  ),
                ),
              ),
            ),
          if (footer != null) Text(footer!),
        ],
      ),
    );
  }
}

/// A single native list row. Use [NativeSection] for several related rows.
class NativeListTile extends StatelessWidget {
  /// Creates a tile showing [row].
  const NativeListTile({super.key, required this.row, this.testId});

  /// Row content and callbacks.
  final NativeListRow row;

  /// UI test identifier.
  final String? testId;

  @override
  Widget build(BuildContext context) =>
      NativeSection(rows: <NativeListRow>[row], inset: false, testId: testId);
}

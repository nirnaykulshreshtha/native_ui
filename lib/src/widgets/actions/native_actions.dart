import 'package:flutter/widgets.dart';

import '../../bridge/messages.g.dart';
import '../../catalog/capabilities.dart';
import '../../platform/native_component.dart';
import '../../tokens/native_bar_items.dart';
import '../../tokens/native_tokens.dart';
import '../containers/native_surfaces.dart';
import '../foundations/native_foundations.dart';
import '../foundations/native_rich_text.dart';
import 'native_button_options.dart';
import '../native_platform_options.dart';

/// Visual style of a [NativeIconButton].
enum NativeIconButtonStyle {
  /// No background.
  plain,

  /// Filled background.
  filled,

  /// Tonal background.
  tonal,

  /// Outline.
  outlined,
}

/// Icon-only button, optionally a toggle with shape morphing on Android.
class NativeIconButton extends NativeComponentWidget {
  /// Creates an icon button.
  const NativeIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    this.onPressed,
    this.style = NativeIconButtonStyle.plain,
    this.ios,
    this.android = const NativeIconButtonAndroidOptions(),
    this.badge,
    this.color,
    super.testId,
    super.policy,
  }) : selected = null,
       selectedIcon = null,
       onChanged = null;

  /// Creates an icon button that stays selected.
  const NativeIconButton.toggle({
    super.key,
    required this.icon,
    this.selectedIcon,
    required this.semanticLabel,
    required bool this.selected,
    required this.onChanged,
    this.style = NativeIconButtonStyle.tonal,
    this.ios,
    this.android = const NativeIconButtonAndroidOptions(),
    this.color,
    super.testId,
    super.policy,
  }) : onPressed = null,
       badge = null;

  /// Icon.
  final NativeIconToken icon;

  /// Icon while selected.
  final NativeIconToken? selectedIcon;

  /// Accessibility label, since there is no visible text.
  final String semanticLabel;

  /// Called when pressed. Null disables the button.
  final VoidCallback? onPressed;

  /// Whether a toggle is selected.
  final bool? selected;

  /// Called with the requested value of a toggle.
  final ValueChanged<bool>? onChanged;

  /// Visual style.
  final NativeIconButtonStyle style;

  /// Liquid Glass style and size on iOS.
  final NativeIconButtonIosOptions? ios;

  /// Size on Android.
  final NativeIconButtonAndroidOptions android;

  /// Short badge text; empty shows a dot.
  final String? badge;

  /// Tint.
  final Color? color;

  @override
  Widget build(BuildContext context) => host(
    componentId: NativeComponentIds.iconButton,
    semanticLabel: semanticLabel,
    props: WireIconButtonProps(
      icon: wireIcon(icon)!,
      selectedIcon: wireIcon(selectedIcon),
      style: WireIconButtonStyle.values.byName(
        (isIosTarget ? ios?.style?.name : null) ?? style.name,
      ),
      size: isIosTarget
          ? wireSizeFromIos(ios?.controlSize)
          : WireAndroidButtonSize.values.byName(android.size.name),
      selected: selected,
      badge: badge,
      tintArgb: color?.toARGB32(),
    ),
    controlled: selected != null,
    passive: false,
    onEvent: onPressed == null && onChanged == null
        ? null
        : (payload) {
            if (payload is WirePressedEvent) onPressed?.call();
            if (payload is WireToggledEvent) {
              onChanged?.call(payload.value ?? false);
            }
          },
    estimateSize: (_) => Size.square(switch (android.size) {
      NativeAndroidButtonSize.large => 96,
      NativeAndroidButtonSize.extraLarge => 136,
      NativeAndroidButtonSize.medium => 56,
      _ => 48,
    }),
    fallback: (_) => fallbackTap(
      semanticLabel,
      checked: selected,
      onTap: selected == null ? onPressed : () => onChanged?.call(!selected!),
    ),
  );
}

/// How many items of a [NativeButtonGroup] can be selected.
enum NativeGroupSelection {
  /// Items are plain actions.
  none,

  /// Exactly one item is selected.
  single,

  /// Any number of items can be selected.
  multiple,
}

/// Related buttons in one native view: Material 3 Expressive `ButtonGroup` with
/// sibling compression, or connected buttons; glass buttons that blend on iOS.
class NativeButtonGroup extends NativeComponentWidget {
  /// Creates a group of actions, using each item's `onPressed`.
  const NativeButtonGroup({
    super.key,
    required this.items,
    this.ios,
    this.android = const NativeButtonGroupAndroidOptions(),
    this.connected = false,
    super.testId,
    super.policy,
  }) : selection = NativeGroupSelection.none,
       selected = const <int>{},
       onSelectionChanged = null;

  /// Creates a group whose items stay selected.
  const NativeButtonGroup.selectable({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelectionChanged,
    this.selection = NativeGroupSelection.single,
    this.ios,
    this.android = const NativeButtonGroupAndroidOptions(),
    this.connected = true,
    super.testId,
    super.policy,
  });

  /// Buttons in reading order.
  final List<NativeBarItem> items;

  /// Selection mode.
  final NativeGroupSelection selection;

  /// Selected indexes, owned by the app.
  final Set<int> selected;

  /// Called with the requested selection.
  final ValueChanged<Set<int>>? onSelectionChanged;

  /// Glass and size on iOS.
  final NativeButtonGroupIosOptions? ios;

  /// Size on Android.
  final NativeButtonGroupAndroidOptions android;

  /// Whether buttons touch and share outer corners.
  final bool connected;

  void _onEvent(WireEventPayload payload) {
    switch (payload) {
      case WireItemPressedEvent(:final index)
          when index >= 0 && index < items.length:
        if (selection == NativeGroupSelection.none) {
          items[index].onPressed?.call();
        } else {
          onSelectionChanged?.call(<int>{index});
        }
      case WireItemToggledEvent(:final index, :final value)
          when index >= 0 && index < items.length:
        onSelectionChanged?.call(
          value
              ? <int>{...selected, index}
              : selected.where((i) => i != index).toSet(),
        );
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => host(
    componentId: NativeComponentIds.buttonGroup,
    props: WireButtonGroupProps(
      items: <WireItem>[
        for (final item in items)
          wireBarItem(item)
            ..enabled =
                item.enabled &&
                (selection == NativeGroupSelection.none
                    ? item.onPressed != null
                    : onSelectionChanged != null),
      ],
      selected: selected.toList()..sort(),
      selection: WireGroupSelection.values.byName(selection.name),
      connected: connected,
      size: isIosTarget
          ? wireSizeFromIos(ios?.controlSize)
          : WireAndroidButtonSize.values.byName(android.size.name),
      glass: isIosTarget ? wireGlass(ios?.glass) : null,
    ),
    controlled: selection != NativeGroupSelection.none,
    onEvent: _onEvent,
    estimateSize: (scale) => Size(
      items.fold<double>(
        0,
        (sum, i) => sum + 40 + (i.label?.length ?? 2) * 9 * scale,
      ),
      56,
    ),
    fallback: (_) => fallbackItems(
      labels: <String>[
        for (final i in items) i.label ?? i.semanticLabel ?? i.icon!.name,
      ],
      selectedIndex: selected.firstOrNull,
      onTap: (i) => _onEvent(
        selection == NativeGroupSelection.multiple
            ? WireItemToggledEvent(index: i, value: !selected.contains(i))
            : WireItemPressedEvent(index: i),
      ),
    ),
  );
}

/// One entry of a menu, action sheet, or dialog.
@immutable
class NativeMenuItem {
  /// Creates an entry.
  const NativeMenuItem({
    required this.title,
    this.subtitle,
    this.icon,
    this.enabled = true,
    this.destructive = false,
    this.checked = false,
    this.dividerBefore = false,
    this.onSelected,
  });

  /// Title.
  final String title;

  /// Secondary text.
  final String? subtitle;

  /// Icon.
  final NativeIconToken? icon;

  /// Whether it can be chosen.
  final bool enabled;

  /// Whether it is destructive.
  final bool destructive;

  /// Whether it shows a checkmark.
  final bool checked;

  /// Whether a separator precedes it.
  final bool dividerBefore;

  /// Called when chosen.
  final VoidCallback? onSelected;
}

/// Maps a menu entry to its wire form.
WireMenuItem wireMenuItem(NativeMenuItem item, {bool isCancel = false}) =>
    WireMenuItem(
      title: item.title,
      subtitle: item.subtitle,
      icon: wireIcon(item.icon),
      enabled: item.enabled,
      destructive: item.destructive,
      checked: item.checked,
      isCancel: isCancel,
      dividerBefore: item.dividerBefore,
    );

void _select(List<NativeMenuItem> items, int index) {
  if (index >= 0 && index < items.length && items[index].enabled) {
    items[index].onSelected?.call();
  }
}

Widget _menuFallback(
  String label,
  List<NativeMenuItem> items,
  VoidCallback? onPressed,
) => Wrap(
  children: <Widget>[
    fallbackTap(label, onTap: onPressed),
    for (final (i, item) in items.indexed)
      fallbackTap(item.title, onTap: () => _select(items, i)),
  ],
);

/// Button that opens a native menu: SwiftUI `Menu`, Material 3 `DropdownMenu`.
class NativeMenu extends NativeComponentWidget {
  /// Creates a menu button. Provide [label], [icon], or both.
  const NativeMenu({
    super.key,
    required this.items,
    this.label,
    this.icon,
    this.variant = NativeButtonVariant.tonal,
    this.ios,
    this.color,
    this.semanticLabel,
    super.testId,
    super.policy,
  }) : assert(label != null || icon != null, 'Provide a label or an icon.');

  /// Menu entries.
  final List<NativeMenuItem> items;

  /// Button text.
  final String? label;

  /// Button icon.
  final NativeIconToken? icon;

  /// Button style.
  final NativeButtonVariant variant;

  /// Liquid Glass style on iOS.
  final NativeMenuIosOptions? ios;

  /// Button tint.
  final Color? color;

  /// Accessibility label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => host(
    componentId: NativeComponentIds.menu,
    semanticLabel: semanticLabel,
    props: WireMenuProps(
      kind: WireMenuKind.menu,
      label: label,
      icon: wireIcon(icon),
      items: items.map(wireMenuItem).toList(),
      variant: WireButtonVariant.values.byName(
        (isIosTarget ? ios?.style?.name : null) ?? variant.name,
      ),
      tintArgb: color?.toARGB32(),
    ),
    onEvent: (payload) {
      if (payload is WireItemPressedEvent) _select(items, payload.index);
    },
    estimateSize: (_) => Size(48 + (label?.length ?? 0) * 9.0, 48),
    fallback: (_) =>
        _menuFallback(label ?? semanticLabel ?? icon!.name, items, null),
  );
}

/// Main action with a menu of alternatives: Material 3 Expressive
/// `SplitButtonLayout`, a button with an attached menu on iOS.
class NativeSplitButton extends NativeComponentWidget {
  /// Creates a split button.
  const NativeSplitButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.items,
    this.icon,
    this.variant = NativeButtonVariant.filled,
    this.ios,
    this.color,
    super.testId,
    super.policy,
  });

  /// Main action text.
  final String label;

  /// Main action icon.
  final NativeIconToken? icon;

  /// Called for the main action.
  final VoidCallback? onPressed;

  /// Alternatives in the menu.
  final List<NativeMenuItem> items;

  /// Button style.
  final NativeButtonVariant variant;

  /// Liquid Glass style on iOS.
  final NativeMenuIosOptions? ios;

  /// Tint.
  final Color? color;

  @override
  Widget build(BuildContext context) => host(
    componentId: NativeComponentIds.menu,
    props: WireMenuProps(
      kind: WireMenuKind.split,
      label: label,
      icon: wireIcon(icon),
      items: items.map(wireMenuItem).toList(),
      variant: WireButtonVariant.values.byName(
        (isIosTarget ? ios?.style?.name : null) ?? variant.name,
      ),
      tintArgb: color?.toARGB32(),
    ),
    passive: false,
    onEvent: onPressed == null
        ? null
        : (payload) {
            if (payload is! WireItemPressedEvent) return;
            if (payload.index == -1) {
              onPressed!();
            } else {
              _select(items, payload.index);
            }
          },
    estimateSize: (_) => Size(110 + label.length * 9.0, 48),
    fallback: (_) => _menuFallback(label, items, onPressed),
  );
}

/// Size of a [NativeFloatingActionButton].
enum NativeFabSize {
  /// 40dp.
  small,

  /// 56dp.
  regular,

  /// 80dp.
  medium,

  /// 96dp.
  large,
}

/// Floating action button, optionally opening an action menu (Material 3
/// Expressive `FloatingActionButtonMenu`). A glass button on iOS.
class NativeFloatingActionButton extends NativeComponentWidget {
  /// Creates a floating action button.
  const NativeFloatingActionButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.label,
    this.extended = true,
    this.size = NativeFabSize.regular,
    this.color,
    super.testId,
    super.policy,
  }) : items = const <NativeMenuItem>[];

  /// Creates a button that opens a menu of actions.
  const NativeFloatingActionButton.menu({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.items,
    this.color,
    super.testId,
    super.policy,
  }) : onPressed = null,
       label = null,
       extended = false,
       size = NativeFabSize.regular;

  /// Icon.
  final NativeIconToken icon;

  /// Accessibility label.
  final String semanticLabel;

  /// Text of an extended button.
  final String? label;

  /// Whether [label] is shown; changes animate.
  final bool extended;

  /// Size of a button without a label.
  final NativeFabSize size;

  /// Called when pressed.
  final VoidCallback? onPressed;

  /// Menu actions.
  final List<NativeMenuItem> items;

  /// Tint.
  final Color? color;

  @override
  Widget build(BuildContext context) => host(
    componentId: NativeComponentIds.fab,
    semanticLabel: semanticLabel,
    props: WireFabProps(
      icon: wireIcon(icon)!,
      label: label,
      size: WireFabSize.values.byName(size.name),
      extended: extended && label != null,
      items: items.map(wireMenuItem).toList(),
      tintArgb: color?.toARGB32(),
    ),
    passive: false,
    onEvent: onPressed == null && items.isEmpty
        ? null
        : (payload) {
            if (payload is! WireItemPressedEvent) return;
            if (payload.index == -1) {
              onPressed?.call();
            } else {
              _select(items, payload.index);
            }
          },
    estimateSize: (_) => extended && label != null
        ? Size(72 + label!.length * 9, 56)
        : Size.square(switch (size) {
            NativeFabSize.small => 48,
            NativeFabSize.regular => 56,
            NativeFabSize.medium => 80,
            NativeFabSize.large => 96,
          }),
    fallback: (_) => _menuFallback(semanticLabel, items, onPressed),
  );
}

/// Text that acts as a link.
class NativeLink extends StatelessWidget {
  /// Creates a link. Opening a URL is up to [onPressed].
  const NativeLink(
    this.text, {
    super.key,
    required this.onPressed,
    this.role = NativeTextRole.body,
    this.testId,
  });

  /// Link text.
  final String text;

  /// Called when activated.
  final VoidCallback onPressed;

  /// Text role.
  final NativeTextRole role;

  /// UI test identifier.
  final String? testId;

  @override
  Widget build(BuildContext context) => NativeRichText(
    spans: <NativeTextSpan>[NativeTextSpan(text, onTap: onPressed)],
    role: role,
    testId: testId,
  );
}

import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import '../catalog_entry.dart';
import '../demo.dart';

const List<(String, NativeIconToken)> _actions = <(String, NativeIconToken)>[
  ('Edit', NativeIconToken.edit),
  ('Share', NativeIconToken.share),
  ('Send', NativeIconToken.send),
];

List<NativeBarItem> _items(Demo d, {bool labels = true, bool icons = true}) =>
    <NativeBarItem>[
      for (final (label, icon) in _actions)
        NativeBarItem(
          label: labels ? label : null,
          icon: icons || !labels ? icon : null,
          semanticLabel: label,
          onPressed: () => d.event(label),
        ),
    ];

List<NativeMenuItem> _menu(Demo d) => <NativeMenuItem>[
  NativeMenuItem(
    title: 'Duplicate',
    icon: NativeIconToken.add,
    onSelected: () => d.event('Duplicate'),
  ),
  NativeMenuItem(
    title: 'Pinned',
    checked: d.value('pinned', true),
    onSelected: () {
      d.set('pinned', !d.value('pinned', true));
      d.event('Pinned');
    },
  ),
  NativeMenuItem(
    title: 'Archive',
    subtitle: 'Not available offline',
    enabled: false,
    onSelected: () {},
  ),
  NativeMenuItem(
    title: 'Delete',
    icon: NativeIconToken.delete,
    destructive: true,
    dividerBefore: true,
    onSelected: () => d.event('Delete'),
  ),
];

NativeButtonIosOptions _buttonIos(Demo d, Color? tint) {
  d.group('iOS');
  final iosStyle = d.choice(
    'Style',
    NativeIosButtonStyle.values,
    initial: NativeIosButtonStyle.glassProminent,
  );
  final glass = d.choice('Glass', NativeLiquidGlassVariant.values);
  final interactive = d.flag('Glass reacts to touch', initial: true);
  final role = d.choice('Role', NativeIosButtonRole.values);
  final control = d.choice(
    'Control size',
    NativeIosControlSize.values,
    initial: NativeIosControlSize.large,
  );
  final border = d.choice('Border shape', NativeIosButtonBorderShape.values);
  final sizing = d.choice('Sizing', NativeIosButtonSizing.values);
  final repeat = d.choice('Repeat', NativeIosButtonRepeatBehavior.values);
  return NativeButtonIosOptions(
    // Automatic here means: follow the variant.
    style: iosStyle == NativeIosButtonStyle.automatic ? null : iosStyle,
    glass: NativeLiquidGlassOptions(
      variant: glass,
      tint: tint,
      interactive: interactive,
    ),
    role: role,
    controlSize: control,
    borderShape: border,
    cornerRadius: border == NativeIosButtonBorderShape.roundedRectangle
        ? 14
        : null,
    sizing: sizing,
    repeatBehavior: repeat,
  );
}

NativeButtonAndroidOptions _buttonAndroid(Demo d) {
  d.group('Android');
  final size = d.choice(
    'Size',
    NativeAndroidButtonSize.values,
    initial: NativeAndroidButtonSize.medium,
  );
  final shape = d.choice('Shape', NativeAndroidButtonShape.values);
  final pressed = d.choice('Pressed shape', NativeAndroidButtonShape.values);
  final motion = d.choice('Motion', NativeAndroidMotionScheme.values);
  final elevated = d.flag('Extra elevation');
  final outline = d.flag('Thick border');
  return NativeButtonAndroidOptions(
    size: size,
    shape: shape,
    cornerRadius: shape == NativeAndroidButtonShape.automatic ? null : 18,
    pressedShape: pressed,
    pressedCornerRadius: pressed == NativeAndroidButtonShape.automatic
        ? null
        : 8,
    motionScheme: motion,
    elevation: elevated
        ? const NativeAndroidButtonElevation(
            defaultElevation: 6,
            pressedElevation: 12,
          )
        : null,
    border: outline
        ? NativeAndroidBorderStroke(width: 2, color: d.colors.accent)
        : null,
  );
}

Widget _button(Demo d) {
  final variant = d.choice(
    'Variant',
    NativeButtonVariant.values,
    initial: NativeButtonVariant.filled,
  );
  final icon = d.flag('Icon', initial: true);
  final trailing = d.flag('Icon after the label');
  final enabled = d.flag('Enabled', initial: true);
  final loading = d.flag('Loading');
  final tinted = d.flag('Pink tint');
  final fill = d.flag('Full width');
  d.eventRow();

  final tint = tinted ? const Color(0xFFE91E63) : null;
  // Declaring a platform's options also adds their rows.
  final ios = isIos ? _buttonIos(d, tint) : null;
  final android = isIos ? null : _buttonAndroid(d);
  final button = NativeButton(
    label: 'Continue',
    icon: icon ? NativeIconToken.star : null,
    iconPosition: trailing
        ? NativeButtonIconPosition.trailing
        : NativeButtonIconPosition.leading,
    variant: variant,
    enabled: enabled,
    loading: loading,
    tintColor: tint,
    testId: 'demo_button',
    ios: ios,
    android: android,
    onDiagnostics: d.model.record,
    onPressed: () {
      final presses = d.value('presses', 0) + 1;
      d
        ..set('presses', presses)
        ..event('Pressed ${presses}x');
    },
  );
  return Backdrop(
    child: fill ? SizedBox(width: double.infinity, child: button) : button,
  );
}

/// The iOS choice between a button's own style and Liquid Glass.
NativeIosGlassStyle? _glassStyle(Demo d) => d.choice<NativeIosGlassStyle?>(
  'Liquid Glass',
  const <NativeIosGlassStyle?>[
    null,
    NativeIosGlassStyle.glass,
    NativeIosGlassStyle.glassProminent,
  ],
  initial: NativeIosGlassStyle.glass,
  label: (v) => v?.name ?? 'off',
);

/// Buttons, groups, menus, and floating actions.
final List<CatalogEntry> actionEntries = <CatalogEntry>[
  const CatalogEntry(
    id: 'button',
    title: 'Button',
    icon: NativeIconToken.checkCircle,
    summary: 'Starts an action, with every style option of this platform.',
    ios: 'SwiftUI Button with .glass, .glassProminent, or a system style',
    android: 'Compose Button family with expressive sizes and morphing shapes',
    needs: kGlassNeeds,
    keywords: 'liquid glass expressive tint prominent',
    edgeToEdge: true,
    demo: _button,
    code: '''NativeButton(label: 'Continue', onPressed: next)''',
    iosCode: '''NativeButton(
  label: 'Continue',
  icon: NativeIconToken.star,
  ios: const NativeButtonIosOptions(
    style: NativeIosButtonStyle.glassProminent,
  ),
  onPressed: next,
)''',
    androidCode: '''NativeButton(
  label: 'Continue',
  icon: NativeIconToken.star,
  android: const NativeButtonAndroidOptions(
    size: NativeAndroidButtonSize.medium,
    shape: NativeAndroidButtonShape.pill,
    pressedShape: NativeAndroidButtonShape.square,
  ),
  onPressed: next,
)''',
  ),
  CatalogEntry(
    id: 'icon_button',
    title: 'Icon Button',
    icon: NativeIconToken.favorite,
    summary: 'A button or toggle with only an icon.',
    ios: 'SwiftUI Button or Toggle with an SF Symbol',
    android: 'Compose IconButton and IconToggleButton with morphing shapes',
    needs: kGlassNeeds,
    edgeToEdge: true,
    code: '''NativeIconButton.toggle(
  icon: NativeIconToken.favoriteOutline,
  selectedIcon: NativeIconToken.favorite,
  semanticLabel: 'Favorite',
  selected: favorite,
  onChanged: (v) => setState(() => favorite = v),
)''',
    demo: (d) {
      final style = d.choice(
        'Style',
        NativeIconButtonStyle.values,
        initial: NativeIconButtonStyle.tonal,
      );
      final ios = isIos
          ? NativeIconButtonIosOptions(
              style: _glassStyle(d),
              controlSize: d.choice(
                'Control size',
                NativeIosControlSize.values,
                initial: NativeIosControlSize.small,
              ),
            )
          : null;
      final android = isIos
          ? const NativeIconButtonAndroidOptions()
          : NativeIconButtonAndroidOptions(
              size: d.choice(
                'Size',
                NativeAndroidButtonSize.values,
                initial: NativeAndroidButtonSize.small,
              ),
            );
      final badge = d.flag('Badge', initial: true);
      d.eventRow();
      return Backdrop(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 24,
          children: <Widget>[
            NativeIconButton(
              icon: NativeIconToken.notifications,
              semanticLabel: 'Notifications',
              style: style,
              ios: ios,
              android: android,
              badge: badge ? '3' : null,
              onPressed: () => d.event('Notifications'),
            ),
            NativeIconButton.toggle(
              icon: NativeIconToken.favoriteOutline,
              selectedIcon: NativeIconToken.favorite,
              semanticLabel: 'Favorite',
              style: style,
              ios: ios,
              android: android,
              selected: d.value('favorite', false),
              onChanged: (v) {
                d.set('favorite', v);
                d.event(v ? 'Added to favorites' : 'Removed');
              },
            ),
          ],
        ),
      );
    },
  ),
  CatalogEntry(
    id: 'toggle_button',
    title: 'Toggle Button',
    icon: NativeIconToken.like,
    summary: 'A labelled button that stays on.',
    ios: 'SwiftUI Toggle with the button style',
    android: 'Compose ToggleButton, which morphs its shape when checked',
    code: '''NativeToggleButton(
  label: 'Following',
  icon: NativeIconToken.check,
  value: following,
  onChanged: (v) => setState(() => following = v),
)''',
    demo: (d) => NativeToggleButton(
      label: 'Following',
      icon: d.flag('Icon', initial: true) ? NativeIconToken.check : null,
      value: d.value('on', true),
      onChanged: d.flag('Enabled', initial: true)
          ? (v) => d.set('on', v)
          : null,
    ),
  ),
  CatalogEntry(
    id: 'button_group',
    title: 'Button Group',
    icon: NativeIconToken.list,
    summary:
        'Related actions side by side, moving together the way this platform '
        'does it.',
    ios: 'Glass buttons in one GlassEffectContainer',
    android: 'Compose ButtonGroup or connected ToggleButtons',
    needs: kGlassNeeds,
    keywords: 'connected segmented expressive',
    edgeToEdge: true,
    code: '''NativeButtonGroup.selectable(
  selection: NativeGroupSelection.multiple,
  selected: styles,
  onSelectionChanged: (v) => setState(() => styles = v),
  items: const [
    NativeBarItem(label: 'Bold'),
    NativeBarItem(label: 'Italic'),
  ],
)''',
    demo: (d) {
      final selection = d.choice('Selection', NativeGroupSelection.values);
      final connected = d.flag('Connected');
      final icons = d.flag('Icons', initial: true);
      d.eventRow();
      if (selection == NativeGroupSelection.none) {
        return Backdrop(
          child: NativeButtonGroup(
            items: _items(d, icons: icons),
            connected: connected,
          ),
        );
      }
      return Backdrop(
        child: NativeButtonGroup.selectable(
          items: _items(d, icons: icons),
          selection: selection,
          connected: connected,
          selected: d.value('selected', const <int>{0}),
          onSelectionChanged: (v) {
            d.set('selected', v);
            d.event('Selected ${v.map((i) => _actions[i].$1).join(', ')}');
          },
        ),
      );
    },
  ),
  CatalogEntry(
    id: 'split_button',
    title: 'Split Button',
    icon: NativeIconToken.chevronDown,
    summary: 'A main action with related ones in a menu.',
    ios: 'SwiftUI Button and Menu side by side',
    android: 'Compose SplitButtonLayout with a DropdownMenu',
    needs: kGlassNeeds,
    code: '''NativeSplitButton(
  label: 'Send',
  icon: NativeIconToken.send,
  onPressed: send,
  items: [
    NativeMenuItem(title: 'Schedule', onSelected: schedule),
  ],
)''',
    demo: (d) {
      final button = NativeSplitButton(
        label: 'Send',
        icon: NativeIconToken.send,
        variant: d.choice('Variant', const <NativeButtonVariant>[
          NativeButtonVariant.filled,
          NativeButtonVariant.tonal,
          NativeButtonVariant.outlined,
          NativeButtonVariant.elevated,
        ]),
        ios: isIos ? NativeMenuIosOptions(style: _glassStyle(d)) : null,
        onPressed: () => d.event('Send'),
        items: _menu(d),
      );
      d.eventRow();
      return button;
    },
  ),
  CatalogEntry(
    id: 'fab',
    title: 'Floating Action Button',
    icon: NativeIconToken.addCircle,
    summary: 'The main action of a screen, or a small menu of actions.',
    ios: 'Prominent glass button, with a Menu for several actions',
    android: 'Compose FloatingActionButton and FloatingActionButtonMenu',
    needs: kGlassNeeds,
    keywords: 'fab extended expressive menu',
    edgeToEdge: true,
    code: '''NativeScaffold(
  floatingActionButton: NativeFloatingActionButton.menu(
    icon: NativeIconToken.add,
    semanticLabel: 'Create',
    items: [
      NativeMenuItem(title: 'Note', onSelected: newNote),
    ],
  ),
  body: body,
)''',
    demo: (d) {
      final menu = d.flag('Action menu');
      final label = d.flag('Label');
      final size = d.choice(
        'Size',
        NativeFabSize.values,
        initial: NativeFabSize.regular,
      );
      d.eventRow();
      return SizedBox(
        height: 320,
        child: Align(
          alignment: AlignmentDirectional.bottomEnd,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: menu
                ? NativeFloatingActionButton.menu(
                    icon: NativeIconToken.add,
                    semanticLabel: 'Create',
                    items: <NativeMenuItem>[
                      for (final (title, icon) in _actions)
                        NativeMenuItem(
                          title: title,
                          icon: icon,
                          onSelected: () => d.event(title),
                        ),
                    ],
                  )
                : NativeFloatingActionButton(
                    icon: NativeIconToken.add,
                    semanticLabel: 'Create',
                    label: label ? 'Create' : null,
                    size: size,
                    onPressed: () => d.event('Create'),
                  ),
          ),
        ),
      );
    },
  ),
  CatalogEntry(
    id: 'menu',
    title: 'Menu',
    icon: NativeIconToken.moreVert,
    summary: 'A button that opens a list of actions.',
    ios: 'SwiftUI Menu',
    android: 'Compose DropdownMenu',
    needs: kGlassNeeds,
    keywords: 'dropdown popup',
    code: '''NativeMenu(
  label: 'Options',
  items: [
    NativeMenuItem(title: 'Duplicate', onSelected: duplicate),
    NativeMenuItem(
      title: 'Delete',
      destructive: true,
      dividerBefore: true,
      onSelected: delete,
    ),
  ],
)''',
    demo: (d) {
      final menu = NativeMenu(
        label: d.flag('Label', initial: true) ? 'Options' : null,
        icon: NativeIconToken.moreVert,
        semanticLabel: 'Options',
        ios: isIos ? NativeMenuIosOptions(style: _glassStyle(d)) : null,
        items: _menu(d),
      );
      d.eventRow();
      return menu;
    },
  ),
  CatalogEntry(
    id: 'context_menu',
    title: 'Context Menu',
    icon: NativeIconToken.menu,
    summary: 'Hold any Flutter widget to open a menu of actions.',
    ios: 'UIMenu opened where the press happened',
    android: 'Compose DropdownMenu at the press',
    code: '''NativeContextMenu(
  items: [NativeMenuItem(title: 'Copy', onSelected: copy)],
  child: const Text('Hold me'),
)''',
    demo: (d) {
      d.eventRow();
      return NativeContextMenu(
        items: _menu(d),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: d.colors.accentContainer,
            borderRadius: BorderRadius.circular(NativeShapes.large),
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text('Hold here', style: d.bodyStyle),
          ),
        ),
      );
    },
  ),
  CatalogEntry(
    id: 'link',
    title: 'Link',
    icon: NativeIconToken.arrowForward,
    summary: 'Tappable text.',
    ios: 'SwiftUI Text with an AttributedString link',
    android: 'Compose Text with a LinkAnnotation',
    code: '''NativeLink('Privacy policy', onPressed: openPolicy)''',
    demo: (d) {
      d.eventRow();
      return NativeLink(
        'Privacy policy',
        onPressed: () => d.event('Opened the link'),
      );
    },
  ),
];

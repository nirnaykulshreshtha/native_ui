import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import '../catalog_entry.dart';
import '../demo.dart';

class _Box extends StatefulWidget {
  const _Box({required this.duration, required this.label});

  final Duration duration;
  final String label;

  @override
  State<_Box> createState() => _BoxState();
}

class _BoxState extends State<_Box> {
  bool _end = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(() => _end = !_end),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: AnimatedAlign(
        alignment: _end
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        duration: NativeMotion.resolve(context, widget.duration),
        curve: NativeMotion.standard,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: NativeColors.of(context).accent,
            borderRadius: BorderRadius.circular(NativeShapes.medium),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              widget.label,
              style: TextStyle(color: NativeColors.of(context).onAccent),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Colors, type, icons, shapes, and motion.
final List<CatalogEntry> tokenEntries = <CatalogEntry>[
  CatalogEntry(
    id: 'colors',
    title: 'Colors',
    icon: NativeIconToken.favorite,
    summary:
        'System colors for your Flutter content, read from the device. On '
        'Android 12 and later they follow the wallpaper.',
    ios: 'UIColor system colors',
    android: 'Material color scheme, including dynamic color',
    keywords: 'palette dark mode dynamic',
    code: '''final colors = NativeColors.of(context);
Text('Saved', style: TextStyle(color: colors.secondaryLabel));''',
    demo: (d) => Column(
      spacing: 10,
      children: <Widget>[
        for (final MapEntry(:key, :value) in d.colors.toMap().entries)
          Row(
            spacing: 12,
            children: <Widget>[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: value,
                  border: Border.all(color: d.colors.separator),
                  borderRadius: BorderRadius.circular(NativeShapes.small),
                ),
                child: const SizedBox(width: 48, height: 32),
              ),
              Expanded(child: Text(key, style: d.bodyStyle)),
            ],
          ),
      ],
    ),
  ),
  CatalogEntry(
    id: 'typography',
    title: 'Typography',
    icon: NativeIconToken.edit,
    summary: 'The platform type scale, for Flutter text next to native text.',
    ios: 'Dynamic Type text styles',
    android: 'Material 3 type scale',
    keywords: 'font text style size',
    code: '''Text(
  'Weekend in Lisbon',
  style: NativeTypography.of(context, NativeTextRole.title),
)''',
    demo: (d) {
      final emphasized = d.flag('Emphasized');
      return SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: <Widget>[
            for (final role in NativeTextRole.values)
              Text(
                role.name[0].toUpperCase() + role.name.substring(1),
                style: NativeTypography.of(
                  d.context,
                  role,
                  emphasized: emphasized,
                ),
              ),
          ],
        ),
      );
    },
  ),
  CatalogEntry(
    id: 'icons',
    title: 'Icons',
    icon: NativeIconToken.star,
    summary: 'Every icon name and how this platform draws it.',
    ios: 'SF Symbols',
    android: 'Material icons',
    keywords: 'sf symbols material',
    code: '''const NativeIcon(NativeIconToken.calendar)''',
    demo: (d) => Wrap(
      spacing: 12,
      runSpacing: 16,
      children: <Widget>[
        for (final icon in NativeIconToken.values)
          SizedBox(
            width: 72,
            child: Column(
              spacing: 6,
              children: <Widget>[
                NativeIcon(icon, color: d.colors.accent),
                Text(
                  icon.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NativeTypography.of(d.context, NativeTextRole.caption),
                ),
              ],
            ),
          ),
      ],
    ),
  ),
  CatalogEntry(
    id: 'shapes',
    title: 'Shapes',
    icon: NativeIconToken.home,
    summary: 'Corner radii that match the native components.',
    ios: 'Continuous corners used by the iOS components',
    android: 'Material 3 shape scale',
    keywords: 'corner radius',
    code: '''BorderRadius.circular(NativeShapes.large)''',
    demo: (d) => Wrap(
      spacing: 16,
      runSpacing: 16,
      alignment: WrapAlignment.center,
      children: <Widget>[
        for (final (name, radius) in <(String, double)>[
          ('small', NativeShapes.small),
          ('medium', NativeShapes.medium),
          ('large', NativeShapes.large),
          ('extraLarge', NativeShapes.extraLarge),
          ('full', NativeShapes.full),
        ])
          DecoratedBox(
            decoration: BoxDecoration(
              color: d.colors.accentContainer,
              borderRadius: BorderRadius.circular(radius),
            ),
            child: SizedBox(
              width: 120,
              height: 72,
              child: Center(child: Text(name, style: d.bodyStyle)),
            ),
          ),
      ],
    ),
  ),
  CatalogEntry(
    id: 'motion',
    title: 'Motion',
    icon: NativeIconToken.play,
    summary:
        'Durations and curves that match the native transitions. Tap a box. '
        'Nothing moves when the device has animations turned off.',
    ios: 'Timing close to the system springs',
    android: 'Material emphasized easing',
    keywords: 'animation duration curve spring reduce motion',
    code: '''AnimatedAlign(
  duration: NativeMotion.resolve(context, NativeMotion.medium),
  curve: NativeMotion.standard,
  alignment: alignment,
  child: child,
)''',
    demo: (d) => Column(
      children: <Widget>[
        const _Box(duration: NativeMotion.short, label: 'Short'),
        const _Box(duration: NativeMotion.medium, label: 'Medium'),
        _Box(duration: NativeMotion.long, label: 'Long'),
      ],
    ),
  ),
];

/// App-wide defaults of each platform.
final List<CatalogEntry> themeEntries = <CatalogEntry>[
  CatalogEntry(
    id: 'liquid_glass',
    only: TargetPlatform.iOS,
    title: 'Liquid Glass',
    icon: NativeIconToken.favoriteOutline,
    summary: 'Glass defaults for the whole app. Other pages change too.',
    ios: 'SwiftUI Glass on iOS 26+, system materials before',
    android: 'Not used',
    needs: const <String>['Liquid Glass iOS 26+'],
    keywords: 'theme ios 26 refraction',
    edgeToEdge: true,
    code: '''NativeTheme(
  data: const NativeThemeData(
    ios: NativeIosThemeData(
      glass: LiquidGlassThemeData(
        variant: NativeLiquidGlassVariant.clear,
      ),
    ),
  ),
  child: child,
)''',
    demo: (d) {
      final model = d.model;
      final glass = model.glass;
      d
        ..row(
          choiceRow<NativeLiquidGlassVariant>(
            d.context,
            title: 'Glass',
            values: NativeLiquidGlassVariant.values,
            current: glass.variant,
            label: (v) => v.name,
            onPick: (v) =>
                model.update(() => model.glass = glass.copyWith(variant: v)),
          ),
        )
        ..row(
          NativeListRow(
            title: 'Reacts to touch',
            accessory: NativeListAccessory.toggle,
            value: glass.interactive,
            onChanged: (v) => model.update(
              () => model.glass = glass.copyWith(interactive: v),
            ),
          ),
        );
      return Backdrop(
        child: Column(
          spacing: 16,
          children: <Widget>[
            NativeButton(
              label: 'Glass',
              ios: const NativeButtonIosOptions(
                style: NativeIosButtonStyle.glass,
              ),
              onPressed: () {},
            ),
            NativeButton(
              label: 'Prominent glass',
              ios: const NativeButtonIosOptions(
                style: NativeIosButtonStyle.glassProminent,
              ),
              onPressed: () {},
            ),
            NativeGlassContainer(
              child: Text('Flutter text on glass', style: d.bodyStyle),
            ),
          ],
        ),
      );
    },
  ),
  CatalogEntry(
    id: 'expressive',
    only: TargetPlatform.android,
    title: 'Material 3 Expressive',
    icon: NativeIconToken.star,
    summary: 'Motion and color defaults for the whole app on Android.',
    ios: 'Not used',
    android: 'MaterialExpressiveTheme, MotionScheme, and dynamic color',
    needs: const <String>['Android 7+', 'Wallpaper colors Android 12+'],
    keywords: 'theme android motion scheme dynamic color',
    code: '''NativeTheme(
  data: const NativeThemeData(
    android: NativeAndroidThemeData(
      motionScheme: NativeAndroidMotionScheme.expressive,
      useDynamicColor: true,
    ),
  ),
  child: child,
)''',
    demo: (d) {
      final model = d.model;
      final android = model.android;
      d
        ..row(
          choiceRow<NativeAndroidMotionScheme>(
            d.context,
            title: 'Motion',
            values: NativeAndroidMotionScheme.values,
            current: android.motionScheme,
            label: (v) => v.name,
            onPick: (v) => model.update(
              () => model.android = android.copyWith(motionScheme: v),
            ),
          ),
        )
        ..row(
          NativeListRow(
            title: 'Wallpaper colors',
            accessory: NativeListAccessory.toggle,
            value: android.useDynamicColor,
            onChanged: (v) => model.update(
              () => model.android = android.copyWith(useDynamicColor: v),
            ),
          ),
        );
      return Column(
        spacing: 16,
        children: <Widget>[
          NativeButton(
            label: 'Hold me',
            variant: NativeButtonVariant.filled,
            android: const NativeButtonAndroidOptions(
              size: NativeAndroidButtonSize.large,
              shape: NativeAndroidButtonShape.pill,
              pressedShape: NativeAndroidButtonShape.square,
            ),
            onPressed: () {},
          ),
          NativeToggleButton(
            label: 'Shape changes when on',
            value: d.value('on', false),
            onChanged: (v) => d.set('on', v),
          ),
          const NativeContainedLoadingIndicator(),
        ],
      );
    },
  ),
];

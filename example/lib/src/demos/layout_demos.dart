import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import '../catalog_entry.dart';
import '../demo.dart';

/// Progress, badges, and banners.
final List<CatalogEntry> feedbackEntries = <CatalogEntry>[
  CatalogEntry(
    id: 'loading',
    title: 'Loading Indicator',
    icon: NativeIconToken.refresh,
    summary: 'Shows that something short is under way.',
    ios: 'SwiftUI circular ProgressView',
    android: 'Compose LoadingIndicator and ContainedLoadingIndicator',
    keywords: 'spinner activity',
    code: '''const NativeLoadingIndicator()''',
    demo: (d) {
      final size = d.size('Size', <double>[48, 72, 96]);
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 32,
        children: <Widget>[
          NativeLoadingIndicator(size: size, semanticLabel: 'Loading'),
          NativeContainedLoadingIndicator(size: size, semanticLabel: 'Loading'),
        ],
      );
    },
  ),
  CatalogEntry(
    id: 'progress',
    title: 'Progress Indicator',
    icon: NativeIconToken.chevronForward,
    summary: 'Shows how far something has come.',
    ios: 'SwiftUI ProgressView, linear or circular',
    android: 'Compose progress indicators, flat or wavy',
    keywords: 'wavy linear circular',
    code: '''NativeProgressIndicator.linear(
  value: downloaded,
  android: const NativeProgressAndroidOptions(wavy: true),
)''',
    iosCode: '''NativeProgressIndicator.linear(value: downloaded)''',
    demo: (d) {
      final android = isIos
          ? null
          : NativeProgressAndroidOptions(wavy: d.flag('Wavy', initial: true));
      final value = d.flag('Known progress', initial: true)
          ? d.choice(
              'Progress',
              <double>[0.25, 0.5, 0.75, 1],
              initial: 0.5,
              label: (v) => '${(v * 100).round()}%',
            )
          : null;
      return Column(
        spacing: 32,
        children: <Widget>[
          NativeProgressIndicator.linear(value: value, android: android),
          NativeProgressIndicator.circular(value: value, android: android),
        ],
      );
    },
  ),
  CatalogEntry(
    id: 'badge',
    title: 'Badge',
    icon: NativeIconToken.notifications,
    summary: 'A dot or a short count on top of something else.',
    ios: 'SwiftUI capsule in the system badge color',
    android: 'Compose Badge',
    code: '''const NativeBadge(label: '12')''',
    demo: (d) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 32,
      children: const <Widget>[
        NativeBadge(semanticLabel: 'New'),
        NativeBadge(label: '3'),
        NativeBadge(label: '99+'),
      ],
    ),
  ),
  CatalogEntry(
    id: 'banner',
    title: 'Banner',
    icon: NativeIconToken.info,
    summary: 'A message that stays in the page until it is handled.',
    ios: 'SwiftUI tinted panel',
    android: 'Compose Surface announced to TalkBack',
    code: '''NativeBanner(
  title: 'You are offline',
  message: 'Changes are saved on this device.',
  icon: NativeIconToken.warning,
  actionLabel: 'Retry',
  onAction: retry,
  onClose: hide,
)''',
    demo: (d) {
      final closable = d.flag('Close button', initial: true);
      final action = d.flag('Action', initial: true);
      d.eventRow();
      return NativeBanner(
        title: 'You are offline',
        message: 'Changes are saved on this device.',
        icon: NativeIconToken.warning,
        color: d.flag('Orange') ? const Color(0xFFE8710A) : null,
        actionLabel: action ? 'Retry' : null,
        onAction: action ? () => d.event('Retry') : null,
        onClose: closable ? () => d.event('Close') : null,
      );
    },
  ),
];

/// Text, icons, pictures, and carousels.
final List<CatalogEntry> contentEntries = <CatalogEntry>[
  CatalogEntry(
    id: 'text',
    title: 'Text',
    icon: NativeIconToken.edit,
    summary: 'Text in the platform typeface that follows the text size.',
    ios: 'SwiftUI Text with Dynamic Type styles',
    android: 'Compose Text with the Material 3 type scale',
    keywords: 'typography font heading',
    code: '''const NativeText(
  'Good morning',
  role: NativeTextRole.headline,
  emphasized: true,
  isHeading: true,
)''',
    demo: (d) => SizedBox(
      width: double.infinity,
      child: NativeText(
        'The quick brown fox jumps over the lazy dog',
        role: d.choice(
          'Role',
          NativeTextRole.values,
          initial: NativeTextRole.headline,
        ),
        align: d.choice('Alignment', const <TextAlign>[
          TextAlign.start,
          TextAlign.center,
          TextAlign.end,
        ]),
        emphasized: d.flag('Emphasized'),
        color: d.flag('Accent color') ? d.colors.accent : null,
      ),
    ),
  ),
  CatalogEntry(
    id: 'rich_text',
    title: 'Rich Text',
    icon: NativeIconToken.edit,
    summary: 'Several styles and links in one paragraph.',
    ios: 'SwiftUI Text with an AttributedString',
    android: 'Compose Text with an AnnotatedString',
    code: '''NativeRichText(
  spans: [
    const NativeTextSpan('By joining you accept the '),
    NativeTextSpan('terms', underline: true, onTap: openTerms),
  ],
)''',
    demo: (d) {
      d.eventRow();
      return NativeRichText(
        spans: <NativeTextSpan>[
          const NativeTextSpan('Save '),
          const NativeTextSpan('€40', strikethrough: true),
          const NativeTextSpan(
            ' €25 today',
            fontWeight: NativeFontWeight.bold,
            color: Color(0xFF1E8E3E),
          ),
          const NativeTextSpan(' and read the '),
          NativeTextSpan(
            'terms',
            underline: true,
            onTap: () => d.event('Opened the terms'),
          ),
          const NativeTextSpan(' before you buy.', italic: true),
        ],
      );
    },
  ),
  CatalogEntry(
    id: 'icon',
    title: 'Icon',
    icon: NativeIconToken.star,
    summary: 'One name for an SF Symbol on iOS and a Material icon on Android.',
    ios: 'SwiftUI Image(systemName:) with symbol effects',
    android: 'Compose Icon',
    keywords: 'sf symbols',
    code: '''const NativeIcon(
  NativeIconToken.favorite,
  size: 32,
  ios: NativeIconIosOptions(effect: NativeSymbolEffect.bounce),
)''',
    androidCode: '''const NativeIcon(NativeIconToken.favorite, size: 32)''',
    demo: (d) {
      final icon = d.choice(
        'Icon',
        NativeIconToken.values,
        initial: NativeIconToken.notifications,
      );
      return NativeIcon(
        icon,
        size: d.size('Size', <double>[24, 48, 96], initial: 48),
        color: d.colors.accent,
        ios: isIos
            ? NativeIconIosOptions(
                renderingMode: d.choice(
                  'Rendering',
                  NativeSfSymbolRenderingMode.values,
                  initial: NativeSfSymbolRenderingMode.hierarchical,
                ),
                effect: d.choice('Animation', NativeSymbolEffect.values),
              )
            : null,
        semanticLabel: icon.name,
      );
    },
  ),
  CatalogEntry(
    id: 'image',
    title: 'Image',
    icon: NativeIconToken.play,
    summary: 'A picture from an asset, the web, a file, or memory.',
    ios: 'SwiftUI Image, loaded off the main thread',
    android: 'Compose Image, loaded off the main thread',
    keywords: 'photo picture network asset',
    edgeToEdge: true,
    code: '''NativeImage(
  source: NativeImageSource.asset('assets/lake.png'),
  height: 220,
  cornerRadius: 20,
  semanticLabel: 'A lake between mountains',
)''',
    demo: (d) => Padding(
      padding: const EdgeInsets.all(16),
      child: NativeImage(
        source: NativeImageSource.asset(
          'assets/${d.choice('Picture', <String>['lake', 'dunes', 'night'])}.png',
        ),
        height: 220,
        fit: d.choice(
          'Fit',
          NativeImageFit.values,
          initial: NativeImageFit.cover,
        ),
        cornerRadius: d.size('Corner radius', <double>[0, 20, 60], initial: 20),
        semanticLabel: 'Landscape',
        onDiagnostics: d.model.record,
      ),
    ),
  ),
  CatalogEntry(
    id: 'carousel',
    title: 'Carousel',
    icon: NativeIconToken.arrowForward,
    summary: 'A row of pictures that snap into place.',
    ios: 'SwiftUI ScrollView with view-aligned paging',
    android: 'Compose Material 3 carousels: hero, multi-browse, uncontained',
    keywords: 'gallery hero pager',
    edgeToEdge: true,
    code: '''NativeCarousel(
  style: NativeCarouselStyle.multiBrowse,
  items: [
    for (final trip in trips)
      NativeCarouselItem(
        image: NativeImageSource.asset(trip.photo),
        title: trip.name,
      ),
  ],
  onItemPressed: (i) => open(trips[i]),
)''',
    demo: (d) {
      const names = <String>['Lake', 'Dunes', 'Night'];
      final carousel = NativeCarousel(
        style: d.choice(
          'Style',
          NativeCarouselStyle.values,
          initial: NativeCarouselStyle.multiBrowse,
        ),
        items: <NativeCarouselItem>[
          for (var i = 0; i < 9; i++)
            NativeCarouselItem(
              image: NativeImageSource.asset(
                'assets/${names[i % 3].toLowerCase()}.png',
              ),
              title: names[i % 3],
              subtitle: 'Day ${i + 1}',
            ),
        ],
        onItemPressed: (i) => d.event('Day ${i + 1}'),
      );
      d.eventRow();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: carousel,
      );
    },
  ),
  CatalogEntry(
    id: 'divider',
    title: 'Divider',
    icon: NativeIconToken.menu,
    summary: 'The system separator, horizontal or vertical.',
    ios: 'System separator color',
    android: 'Compose HorizontalDivider and VerticalDivider',
    keywords: 'separator line',
    code: '''const NativeDivider()''',
    demo: (d) {
      final thickness = d.flag('Thick') ? 4.0 : null;
      final color = d.flag('Accent color') ? d.colors.accent : null;
      return Column(
        spacing: 12,
        children: <Widget>[
          Text('Above', style: d.bodyStyle),
          NativeDivider(thickness: thickness, color: color),
          SizedBox(
            height: 32,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 16,
              children: <Widget>[
                Text('Left', style: d.bodyStyle),
                NativeDivider.vertical(thickness: thickness, color: color),
                Text('Right', style: d.bodyStyle),
              ],
            ),
          ),
        ],
      );
    },
  ),
];

/// Cards, glass, scaffolds, and lists.
final List<CatalogEntry> layoutEntries = <CatalogEntry>[
  CatalogEntry(
    id: 'card',
    title: 'Card',
    icon: NativeIconToken.mail,
    summary: 'A native surface behind any Flutter content.',
    ios: 'SwiftUI continuous rounded rectangle in system colors',
    android: 'Compose Surface with Material 3 card colors',
    keywords: 'surface container panel',
    edgeToEdge: true,
    code: '''NativeCard(
  style: NativeCardStyle.elevated,
  onTap: openTrip,
  child: const Text('Any Flutter widget'),
)''',
    demo: (d) {
      final card = NativeCard(
        style: d.choice('Style', NativeCardStyle.values),
        cornerRadius: d.size('Corner radius', <double>[8, 20, 32], initial: 20),
        onTap: () => d.event('Card tapped'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: <Widget>[
            Text(
              'Weekend in Lisbon',
              style: NativeTypography.of(d.context, NativeTextRole.title),
            ),
            Text('Flutter text on a native surface.', style: d.bodyStyle),
          ],
        ),
      );
      d.eventRow();
      return ColoredBox(
        color: d.colors.groupedBackground,
        child: Padding(padding: const EdgeInsets.all(24), child: card),
      );
    },
  ),
  CatalogEntry(
    id: 'glass_container',
    only: TargetPlatform.iOS,
    title: 'Glass Container',
    icon: NativeIconToken.favorite,
    summary: 'Liquid Glass behind any Flutter content.',
    ios: 'SwiftUI glassEffect, or a system material before iOS 26',
    android: 'Compose tonal Surface',
    needs: kGlassNeeds,
    keywords: 'liquid glass blur material',
    edgeToEdge: true,
    code: '''NativeGlassContainer(
  cornerRadius: 28,
  glass: const NativeLiquidGlassOptions(
    variant: NativeLiquidGlassVariant.clear,
  ),
  child: const Text('Over the photo'),
)''',
    demo: (d) => Backdrop(
      child: NativeGlassContainer(
        cornerRadius: d.size('Corner radius', <double>[8, 20, 32], initial: 20),
        glass: NativeLiquidGlassOptions(
          variant: d.choice('Glass', NativeLiquidGlassVariant.values),
          tint: d.flag('Tinted') ? d.colors.accent : null,
        ),
        child: Text(
          'Flutter text on glass',
          textAlign: TextAlign.center,
          style: NativeTypography.of(d.context, NativeTextRole.title),
        ),
      ),
    ),
  ),
  CatalogEntry(
    id: 'list',
    title: 'List',
    icon: NativeIconToken.list,
    summary: 'Grouped native rows. One section is one native view.',
    ios: 'UITableView, inset grouped or plain',
    android: 'Compose ListItem and Switch',
    keywords: 'section table settings list tile',
    edgeToEdge: true,
    code: '''NativeSection(
  header: 'Network',
  rows: [
    NativeListRow(
      title: 'Wi-Fi',
      accessory: NativeListAccessory.toggle,
      value: wifi,
      onChanged: (v) => setState(() => wifi = v),
    ),
  ],
)''',
    demo: (d) {
      final density = d.value('density', 1);
      final section = NativeSection(
        header: 'Network',
        footer: 'Every row here is drawn by the platform.',
        inset: d.flag('Inset group', initial: true),
        testId: 'demo_list',
        rows: <NativeListRow>[
          NativeListRow(
            title: 'Notifications',
            icon: NativeIconToken.notifications,
            iconColor: d.colors.accent,
            accessory: NativeListAccessory.toggle,
            value: d.value('on', true),
            onChanged: (v) => d.set('on', v),
          ),
          NativeListRow(
            title: 'Account',
            subtitle: 'Name, photo, and email',
            icon: NativeIconToken.person,
            accessory: NativeListAccessory.disclosure,
            onTap: () => d.event('Account'),
          ),
          for (final (index, title) in <String>[
            'Compact',
            'Comfortable',
          ].indexed)
            NativeListRow(
              title: title,
              accessory: NativeListAccessory.checkmark,
              value: density == index,
              onTap: () => d.set('density', index),
            ),
          NativeListRow(
            title: 'Sign Out',
            icon: NativeIconToken.logout,
            destructive: true,
            onTap: () => d.event('Sign Out'),
          ),
        ],
      );
      d.eventRow();
      return ColoredBox(color: d.colors.groupedBackground, child: section);
    },
  ),
  CatalogEntry(
    id: 'scaffold',
    title: 'Scaffold',
    icon: NativeIconToken.home,
    summary:
        'A Flutter body with native bars around it. Scroll it: a large title '
        'shrinks and the toolbar moves away.',
    ios: 'UINavigationBar and UITabBar around Flutter content',
    android: 'Material 3 top app bar and navigation bar around Flutter content',
    needs: kGlassNeeds,
    keywords: 'screen layout page',
    edgeToEdge: true,
    code: '''NativeScaffold(
  appBar: const NativeAppBar(
    title: 'Trips',
    variant: NativeAppBarVariant.large,
  ),
  body: ListView(children: trips),
  floatingToolbar: NativeFloatingToolbar(items: actions),
)''',
    demo: (d) => SizedBox(
      height: 420,
      child: NativeScaffold(
        backgroundColor: d.colors.background,
        appBar: NativeAppBar(
          title: 'Trips',
          automaticallyImplyLeading: false,
          variant: d.flag('Large title', initial: true)
              ? NativeAppBarVariant.large
              : NativeAppBarVariant.standard,
        ),
        body: ListView(
          children: <Widget>[
            for (var i = 1; i <= 24; i++)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Text('Trip $i', style: d.bodyStyle),
              ),
          ],
        ),
        floatingToolbar: d.flag('Floating toolbar', initial: true)
            ? NativeFloatingToolbar(
                items: <NativeBarItem>[
                  NativeBarItem(
                    icon: NativeIconToken.edit,
                    semanticLabel: 'Edit',
                    onPressed: () => d.event('Edit'),
                  ),
                  NativeBarItem(
                    icon: NativeIconToken.share,
                    semanticLabel: 'Share',
                    onPressed: () => d.event('Share'),
                  ),
                ],
              )
            : null,
      ),
    ),
  ),
];

import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

import '../catalog_entry.dart';
import '../demo.dart';

List<NativeBarItem> _items(Demo d, {required bool prominent}) =>
    <NativeBarItem>[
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
      NativeBarItem(
        icon: NativeIconToken.delete,
        semanticLabel: 'Delete',
        destructive: true,
        onPressed: () => d.event('Delete'),
      ),
      NativeBarItem(
        icon: NativeIconToken.add,
        semanticLabel: 'Add',
        prominent: prominent,
        onPressed: () => d.event('Add'),
      ),
    ];

List<NativeNavigationDestination> _destinations({
  bool badge = false,
}) => <NativeNavigationDestination>[
  const NativeNavigationDestination(icon: NativeIconToken.home, label: 'Home'),
  NativeNavigationDestination(
    icon: NativeIconToken.mail,
    label: 'Inbox',
    badge: badge ? '3' : null,
  ),
  const NativeNavigationDestination(
    icon: NativeIconToken.person,
    label: 'Profile',
  ),
];

/// Page of the back navigation demo.
class _TripPage extends StatelessWidget {
  const _TripPage({required this.depth, this.closes = false});

  final int depth;
  final bool closes;

  @override
  Widget build(BuildContext context) => NativeScaffold(
    backgroundColor: NativeColors.of(context).background,
    appBar: NativeAppBar(title: closes ? 'New Trip' : 'Trip $depth'),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 24,
        children: <Widget>[
          Text(
            closes
                ? 'The bar added a close button.'
                : 'The bar added this back button.',
            style: NativeTypography.of(context, NativeTextRole.body),
          ),
          if (!closes)
            NativeButton(
              label: 'Go deeper',
              variant: NativeButtonVariant.filled,
              onPressed: () => Navigator.of(context).push(
                NativePageRoute<void>(
                  builder: (_) => _TripPage(depth: depth + 1),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Bars, tabs, toolbars, and page transitions.
final List<CatalogEntry> navigationEntries = <CatalogEntry>[
  CatalogEntry(
    id: 'page_route',
    title: 'Pages and Back',
    icon: NativeIconToken.chevronBack,
    summary:
        'Pages move like the platform\'s own. Swipe from the edge to go back '
        'on iOS; the back gesture shows a preview on Android 14 and later.',
    ios: 'Horizontal push with an interactive edge swipe',
    android: 'Shared-axis motion with predictive back',
    keywords: 'navigator route transition back gesture animation',
    code: '''Navigator.of(context).push(
  NativePageRoute(
    builder: (context) => const NativeScaffold(
      // Adds the back button by itself.
      appBar: NativeAppBar(title: 'Trip'),
      body: TripDetails(),
    ),
  ),
);''',
    demo: (d) => Column(
      spacing: 12,
      children: <Widget>[
        NativeButton(
          label: 'Open a page',
          variant: NativeButtonVariant.filled,
          onPressed: () => Navigator.of(d.context).push(
            NativePageRoute<void>(builder: (_) => const _TripPage(depth: 1)),
          ),
        ),
        NativeButton(
          label: 'Open a full-screen page',
          variant: NativeButtonVariant.tonal,
          onPressed: () => Navigator.of(d.context, rootNavigator: true).push(
            NativePageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => const _TripPage(depth: 1, closes: true),
            ),
          ),
        ),
      ],
    ),
  ),
  CatalogEntry(
    id: 'app_bar',
    title: 'App Bar',
    icon: NativeIconToken.arrowBack,
    summary:
        'Title and actions at the top. It adds a back button when there is a '
        'page to go back to.',
    ios: 'UINavigationBar, with a large title for medium and large',
    android: 'Material 3 top app bars, including the flexible ones',
    needs: kGlassNeeds,
    keywords: 'toolbar navigation bar title header',
    edgeToEdge: true,
    code: '''NativeAppBar(
  title: 'Inbox',
  subtitle: '3 unread',
  actions: [
    NativeBarItem(
      icon: NativeIconToken.search,
      semanticLabel: 'Search',
      onPressed: search,
    ),
  ],
)''',
    demo: (d) {
      final prominent = d.flag('Prominent action', initial: true);
      final bar = NativeAppBar(
        title: 'Inbox',
        subtitle: d.flag('Subtitle') ? '3 unread' : null,
        variant: d.choice('Variant', NativeAppBarVariant.values),
        leading: NativeBarItem(
          icon: NativeIconToken.menu,
          semanticLabel: 'Menu',
          onPressed: () => d.event('Menu'),
        ),
        actions: <NativeBarItem>[
          NativeBarItem(
            icon: NativeIconToken.search,
            semanticLabel: 'Search',
            onPressed: () => d.event('Search'),
          ),
          if (prominent)
            NativeBarItem(
              icon: NativeIconToken.add,
              semanticLabel: 'Compose',
              prominent: true,
              onPressed: () => d.event('Compose'),
            ),
        ],
      );
      d.eventRow();
      return bar;
    },
  ),
  CatalogEntry(
    id: 'navigation_bar',
    title: 'Bottom Navigation',
    icon: NativeIconToken.home,
    summary: 'Switches between the main sections of an app.',
    ios: 'UITabBar, floating Liquid Glass on iOS 26+',
    android: 'Compose NavigationBar',
    needs: kGlassNeeds,
    keywords: 'tab bar bottom bar',
    edgeToEdge: true,
    code: '''NativeNavigationBar(
  selectedIndex: tab,
  onDestinationSelected: (i) => setState(() => tab = i),
  destinations: const [
    NativeNavigationDestination(
      icon: NativeIconToken.home,
      label: 'Home',
    ),
  ],
)''',
    demo: (d) => NativeNavigationBar(
      selectedIndex: d.value('tab', 0),
      onDestinationSelected: (i) => d.set('tab', i),
      destinations: _destinations(badge: d.flag('Badge', initial: true)),
      android: isIos
          ? const NativeNavigationBarAndroidOptions()
          : NativeNavigationBarAndroidOptions(
              showLabels: !d.flag('Label on the selected tab only'),
            ),
    ),
  ),
  CatalogEntry(
    id: 'tab_bar',
    title: 'Tabs',
    icon: NativeIconToken.menu,
    summary: 'Switches between views inside one screen.',
    ios: 'SwiftUI segmented Picker',
    android: 'Compose PrimaryTabRow',
    keywords: 'segmented tab row',
    code: '''NativeTabBar(
  selectedIndex: view,
  onDestinationSelected: (i) => setState(() => view = i),
  destinations: const [
    NativeNavigationDestination(label: 'Day'),
    NativeNavigationDestination(label: 'Week'),
  ],
)''',
    demo: (d) => NativeTabBar(
      selectedIndex: d.value('tab', 0),
      onDestinationSelected: (i) => d.set('tab', i),
      destinations: const <NativeNavigationDestination>[
        NativeNavigationDestination(label: 'Day'),
        NativeNavigationDestination(label: 'Week'),
        NativeNavigationDestination(label: 'Month'),
      ],
      android: isIos
          ? const NativeTabBarAndroidOptions()
          : NativeTabBarAndroidOptions(scrollable: d.flag('Scrollable')),
    ),
  ),
  CatalogEntry(
    id: 'navigation_rail',
    title: 'Navigation Rail',
    icon: NativeIconToken.moreVert,
    summary: 'Side navigation for tablets and landscape.',
    ios: 'Vertical glass buttons in a GlassEffectContainer',
    android: 'Compose NavigationRail',
    needs: kGlassNeeds,
    keywords: 'sidebar tablet',
    edgeToEdge: true,
    code: '''NativeNavigationRail(
  selectedIndex: section,
  onDestinationSelected: (i) => setState(() => section = i),
  destinations: destinations,
)''',
    demo: (d) {
      final tab = d.value('tab', 0);
      final destinations = _destinations(badge: d.flag('Badge', initial: true));
      return SizedBox(
        height: 300,
        child: Row(
          children: <Widget>[
            NativeNavigationRail(
              selectedIndex: tab,
              onDestinationSelected: (i) => d.set('tab', i),
              destinations: destinations,
              showLabels: d.flag('Labels', initial: true),
            ),
            Expanded(
              child: Center(
                child: Text(destinations[tab].label, style: d.bodyStyle),
              ),
            ),
          ],
        ),
      );
    },
  ),
  CatalogEntry(
    id: 'floating_toolbar',
    title: 'Floating Toolbar',
    icon: NativeIconToken.tools,
    summary: 'A floating group of actions for the current screen.',
    ios: 'Glass buttons that blend in one GlassEffectContainer',
    android: 'Compose HorizontalFloatingToolbar and VerticalFloatingToolbar',
    needs: kGlassNeeds,
    keywords: 'actions expressive',
    edgeToEdge: true,
    code: '''NativeFloatingToolbar(
  items: [
    NativeBarItem(
      icon: NativeIconToken.edit,
      semanticLabel: 'Edit',
      onPressed: edit,
    ),
  ],
)''',
    demo: (d) {
      final toolbar = NativeFloatingToolbar(
        items: _items(d, prominent: d.flag('Prominent Add', initial: true)),
        direction: d.flag('Vertical') ? Axis.vertical : Axis.horizontal,
        ios: isIos
            ? NativeToolbarIosOptions(
                glass: NativeLiquidGlassOptions(
                  variant: d.choice('Glass', NativeLiquidGlassVariant.values),
                ),
              )
            : null,
        android: isIos
            ? const NativeToolbarAndroidOptions()
            : NativeToolbarAndroidOptions(vibrant: d.flag('Vibrant')),
      );
      d.eventRow();
      return Backdrop(child: toolbar);
    },
  ),
  CatalogEntry(
    id: 'bottom_app_bar',
    title: 'Bottom App Bar',
    icon: NativeIconToken.share,
    summary: 'Actions docked to the bottom edge.',
    ios: 'UIToolbar',
    android: 'Compose BottomAppBar',
    needs: kGlassNeeds,
    keywords: 'toolbar actions',
    edgeToEdge: true,
    code: '''NativeBottomAppBar(items: actions)''',
    demo: (d) {
      final bar = NativeBottomAppBar(
        items: _items(d, prominent: d.flag('Prominent Add', initial: true)),
      );
      d.eventRow();
      return bar;
    },
  ),
];

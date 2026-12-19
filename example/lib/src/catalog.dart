import 'catalog_entry.dart';
import 'demos/action_demos.dart';
import 'demos/foundation_demos.dart';
import 'demos/input_demos.dart';
import 'demos/layout_demos.dart';
import 'demos/navigation_demos.dart';
import 'demos/overlay_demos.dart';

/// Pages of the Components tab.
final List<CatalogGroup> kComponentGroups = <CatalogGroup>[
  (title: 'Actions', entries: actionEntries),
  (title: 'Text Input', entries: textInputEntries),
  (title: 'Selection', entries: selectionEntries),
  (title: 'Feedback', entries: feedbackEntries),
  (title: 'Content', entries: contentEntries),
  (title: 'Layouts', entries: layoutEntries),
  (title: 'Navigation', entries: navigationEntries),
  (title: 'Presentations', entries: overlayEntries),
];

/// Pages of the Foundations tab.
final List<CatalogGroup> kFoundationGroups = <CatalogGroup>[
  (title: 'Design Tokens', entries: tokenEntries),
  (title: 'Platform Themes', entries: themeEntries),
];

/// Everything, for the search.
List<CatalogGroup> get kAllGroups => <CatalogGroup>[
  ...kComponentGroups,
  ...kFoundationGroups,
];

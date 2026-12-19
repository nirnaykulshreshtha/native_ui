import 'package:flutter/widgets.dart';
import 'package:native_ui/native_ui.dart';

import 'demo.dart';

/// One page of the catalog: a live demo with its code and native mapping.
@immutable
class CatalogEntry {
  /// Creates an entry.
  const CatalogEntry({
    required this.id,
    required this.title,
    required this.icon,
    required this.summary,
    required this.ios,
    required this.android,
    required this.code,
    required this.demo,
    this.keywords = '',
    this.needs = const <String>['iOS 15+', 'Android 7+'],
    this.edgeToEdge = false,
  });

  /// Stable ID used in keys.
  final String id;

  /// Page title.
  final String title;

  /// Row icon.
  final NativeIconToken icon;

  /// What the component is for.
  final String summary;

  /// What draws it on iOS.
  final String ios;

  /// What draws it on Android.
  final String android;

  /// Example code.
  final String code;

  /// Builds the live demo and registers its options.
  final Widget Function(Demo demo) demo;

  /// Extra words for the search.
  final String keywords;

  /// OS versions shown with the code.
  final List<String> needs;

  /// Whether the demo fills its card without padding.
  final bool edgeToEdge;

  /// Whether the entry matches a search for [query].
  bool matches(String query) =>
      '$title $keywords $summary'.toLowerCase().contains(query);
}

/// OS versions of entries with Liquid Glass.
const List<String> kGlassNeeds = <String>[
  'iOS 15+',
  'Liquid Glass iOS 26+',
  'Android 7+',
];

/// Titled group of entries.
typedef CatalogGroup = ({String title, List<CatalogEntry> entries});

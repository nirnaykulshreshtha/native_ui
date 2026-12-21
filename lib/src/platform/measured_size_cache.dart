import 'dart:collection';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../bridge/native_bridge.dart';

/// Remembers the sizes native views reported.
///
/// A list rebuilds its items when they scroll back into view. Starting with the
/// last size instead of an estimate keeps the content around them still.
class MeasuredSizeCache {
  MeasuredSizeCache._();

  static const int _capacity = 256;

  static final Expando<MeasuredSizeCache> _caches = Expando<MeasuredSizeCache>(
    'native_ui_kit measured sizes',
  );

  /// The cache of views rendered through [bridge].
  static MeasuredSizeCache of(NativePlatformBridge bridge) =>
      _caches[bridge] ??= MeasuredSizeCache._();

  final LinkedHashMap<List<Object?>, Size> _sizes =
      LinkedHashMap<List<Object?>, Size>(
        equals: listEquals,
        hashCode: Object.hashAll,
      );

  /// The last size of a view with these properties.
  Size? operator [](List<Object?> key) => _sizes[key];

  /// Stores the size of a view with these properties.
  void operator []=(List<Object?> key, Size size) {
    _sizes
      ..remove(key)
      ..[key] = size;
    if (_sizes.length > _capacity) _sizes.remove(_sizes.keys.first);
  }
}

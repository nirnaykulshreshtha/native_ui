import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Tells a bar how the content below it has scrolled.
class ScrollUnderScope extends InheritedWidget {
  /// Creates the scope.
  const ScrollUnderScope({
    super.key,
    required this.scrolled,
    this.offset,
    required super.child,
  });

  /// Whether content is scrolled away from its start.
  final bool scrolled;

  /// How far the content has scrolled, for a tall bar that shrinks along with
  /// it. Null when the bar animates between its two heights instead.
  final ValueListenable<double>? offset;

  /// The nearest scope, or null.
  static ScrollUnderScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ScrollUnderScope>();

  @override
  bool updateShouldNotify(ScrollUnderScope oldWidget) =>
      scrolled != oldWidget.scrolled || offset != oldWidget.offset;
}

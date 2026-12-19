import 'package:flutter/widgets.dart';

/// Tells overlays how much of the bottom edge the bars around a page cover,
/// including the home indicator.
class BottomBarScope extends InheritedWidget {
  /// Creates the scope.
  const BottomBarScope({super.key, required this.height, required super.child});

  /// Covered height.
  final double height;

  /// The nearest value, or zero without a scope. Does not listen for changes.
  static double read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<BottomBarScope>()?.height ?? 0;

  @override
  bool updateShouldNotify(BottomBarScope oldWidget) =>
      height != oldWidget.height;
}

import 'package:flutter/foundation.dart';

import 'native_tokens.dart';

/// One action in a `NativeAppBar`, `NativeFloatingToolbar`, or
/// `NativeBottomAppBar`.
@immutable
class NativeBarItem {
  /// Creates an action. Provide [icon], [label], or both.
  const NativeBarItem({
    this.icon,
    this.label,
    this.semanticLabel,
    this.badge,
    this.onPressed,
    this.enabled = true,
    this.prominent = false,
    this.destructive = false,
  }) : assert(icon != null || label != null, 'Provide an icon or a label.');

  /// Semantic icon.
  final NativeIconToken? icon;

  /// Visible label, or the accessibility label when [icon] is also set.
  final String? label;

  /// Accessibility label override.
  final String? semanticLabel;

  /// Short badge text.
  final String? badge;

  /// Called when activated. A null callback disables the item.
  final VoidCallback? onPressed;

  /// Whether the item accepts interaction.
  final bool enabled;

  /// Whether the item is the emphasized action.
  final bool prominent;

  /// Whether the item is destructive.
  final bool destructive;
}

/// One destination in a navigation bar, rail, or tab bar.
@immutable
class NativeNavigationDestination {
  /// Creates a destination.
  const NativeNavigationDestination({
    this.icon,
    this.selectedIcon,
    required this.label,
    this.semanticLabel,
    this.badge,
    this.enabled = true,
    this.isSearch = false,
  });

  /// Semantic icon. Required for bars and rails.
  final NativeIconToken? icon;

  /// Icon shown while selected.
  final NativeIconToken? selectedIcon;

  /// Visible label.
  final String label;

  /// Accessibility label override.
  final String? semanticLabel;

  /// Short badge text.
  final String? badge;

  /// Whether the destination can be selected.
  final bool enabled;

  /// Whether this is the search destination, using the system search item on
  /// iOS.
  final bool isSearch;
}

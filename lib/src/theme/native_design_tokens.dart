import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../bridge/messages.g.dart';
import '../bridge/native_bridge.dart';
import '../bridge/wire_mapper.dart';
import '../platform/native_view_host.dart';
import '../widgets/foundations/native_foundations.dart' show NativeTextRole;
import 'native_theme.dart';

bool get _isIos =>
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.macOS;

/// The platform's semantic colors, for Flutter content next to native views.
///
/// iOS uses the system colors. Android uses the Material color scheme,
/// including the colors taken from the user's wallpaper.
@immutable
class NativeColors {
  /// Creates a set of colors.
  const NativeColors({
    required this.accent,
    required this.onAccent,
    required this.accentContainer,
    required this.onAccentContainer,
    required this.background,
    required this.groupedBackground,
    required this.surface,
    required this.surfaceVariant,
    required this.label,
    required this.secondaryLabel,
    required this.separator,
    required this.error,
  });

  factory NativeColors._fromWire(WireColors wire) => NativeColors(
    accent: Color(wire.accent),
    onAccent: Color(wire.onAccent),
    accentContainer: Color(wire.accentContainer),
    onAccentContainer: Color(wire.onAccentContainer),
    background: Color(wire.background),
    groupedBackground: Color(wire.groupedBackground),
    surface: Color(wire.surface),
    surfaceVariant: Color(wire.surfaceVariant),
    label: Color(wire.label),
    secondaryLabel: Color(wire.secondaryLabel),
    separator: Color(wire.separator),
    error: Color(wire.error),
  );

  /// Published platform defaults, used until the native colors arrive.
  factory NativeColors._defaults(Brightness brightness, Color? accentColor) {
    final dark = brightness == Brightness.dark;
    Color pick(int light, int darkValue) => Color(dark ? darkValue : light);
    if (_isIos) {
      final accent = accentColor ?? pick(0xFF007AFF, 0xFF0A84FF);
      return NativeColors(
        accent: accent,
        onAccent: const Color(0xFFFFFFFF),
        accentContainer: accent.withValues(alpha: 0.16),
        onAccentContainer: accent,
        background: pick(0xFFFFFFFF, 0xFF000000),
        groupedBackground: pick(0xFFF2F2F7, 0xFF000000),
        surface: pick(0xFFFFFFFF, 0xFF1C1C1E),
        surfaceVariant: pick(0xFFE5E5EA, 0xFF2C2C2E),
        label: pick(0xFF000000, 0xFFFFFFFF),
        secondaryLabel: pick(0x993C3C43, 0x99EBEBF5),
        separator: pick(0x4A3C3C43, 0x99545458),
        error: pick(0xFFFF3B30, 0xFFFF453A),
      );
    }
    final accent = accentColor ?? pick(0xFF6750A4, 0xFFD0BCFF);
    return NativeColors(
      accent: accent,
      onAccent: accent.computeLuminance() > 0.45
          ? const Color(0xFF000000)
          : const Color(0xFFFFFFFF),
      accentContainer: accentColor == null
          ? pick(0xFFEADDFF, 0xFF4F378B)
          : accent.withValues(alpha: 0.16),
      onAccentContainer: accentColor ?? pick(0xFF21005D, 0xFFEADDFF),
      background: pick(0xFFFEF7FF, 0xFF141218),
      groupedBackground: pick(0xFFFEF7FF, 0xFF141218),
      surface: pick(0xFFF3EDF7, 0xFF211F26),
      surfaceVariant: pick(0xFFE6E0E9, 0xFF36343B),
      label: pick(0xFF1D1B20, 0xFFE6E0E9),
      secondaryLabel: pick(0xFF49454F, 0xFFCAC4D0),
      separator: pick(0xFFCAC4D0, 0xFF49454F),
      error: pick(0xFFB3261E, 0xFFF2B8B5),
    );
  }

  /// Colors for [context].
  ///
  /// Below a [NativeColorScope] these come from the device. Without one they
  /// are the platform's published defaults.
  static NativeColors of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_InheritedColors>()?.colors ??
      _defaultsOf(context);

  static NativeColors _defaultsOf(BuildContext context) {
    final theme = NativeTheme.of(context);
    return NativeColors._defaults(
      theme.brightness ?? MediaQuery.platformBrightnessOf(context),
      (_isIos ? null : theme.android.seedColor) ?? theme.accentColor,
    );
  }

  /// Links, selected items, and filled controls.
  final Color accent;

  /// Content on [accent].
  final Color onAccent;

  /// Quiet tint of [accent].
  final Color accentContainer;

  /// Content on [accentContainer].
  final Color onAccentContainer;

  /// Page background.
  final Color background;

  /// Page background behind grouped lists and cards.
  final Color groupedBackground;

  /// Card or grouped row.
  final Color surface;

  /// Surface that stands out from [surface].
  final Color surfaceVariant;

  /// Main text.
  final Color label;

  /// Supporting text.
  final Color secondaryLabel;

  /// Thin lines.
  final Color separator;

  /// Errors and destructive actions.
  final Color error;

  /// Every color with its name, in declaration order.
  Map<String, Color> toMap() => <String, Color>{
    'accent': accent,
    'onAccent': onAccent,
    'accentContainer': accentContainer,
    'onAccentContainer': onAccentContainer,
    'background': background,
    'groupedBackground': groupedBackground,
    'surface': surface,
    'surfaceVariant': surfaceVariant,
    'label': label,
    'secondaryLabel': secondaryLabel,
    'separator': separator,
    'error': error,
  };

  @override
  bool operator ==(Object other) =>
      other is NativeColors && mapEquals(other.toMap(), toMap());

  @override
  int get hashCode => Object.hashAll(toMap().values);
}

/// Reads the device's real colors and provides them to [NativeColors.of].
///
/// Place one near the root, below [NativeTheme].
class NativeColorScope extends StatefulWidget {
  /// Provides native colors to [child].
  const NativeColorScope({super.key, required this.child});

  /// The subtree.
  final Widget child;

  @override
  State<NativeColorScope> createState() => _NativeColorScopeState();
}

class _NativeColorScopeState extends State<NativeColorScope>
    with WidgetsBindingObserver {
  NativeColors? _colors;
  Object? _request;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.platformBrightnessOf(context);
    _load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The wallpaper colors may have changed while the app was away.
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final request = _request = Object();
    final bridge =
        NativeBridgeScope.maybeOf(context) ?? PigeonNativeBridge.instance;
    final wire = await bridge.getColors(
      WireMapper.mapTheme(NativeTheme.of(context), TextDirection.ltr, null, 1),
    );
    if (!mounted || request != _request) return;
    final colors = wire == null ? null : NativeColors._fromWire(wire);
    if (colors != _colors) setState(() => _colors = colors);
  }

  @override
  Widget build(BuildContext context) => _InheritedColors(
    colors: _colors ?? NativeColors._defaultsOf(context),
    child: widget.child,
  );
}

class _InheritedColors extends InheritedWidget {
  const _InheritedColors({required this.colors, required super.child});

  final NativeColors colors;

  @override
  bool updateShouldNotify(_InheritedColors oldWidget) =>
      colors != oldWidget.colors;
}

/// Platform text styles for Flutter's `Text`, matching `NativeText` roles.
abstract final class NativeTypography {
  /// The style for [role] in the platform's scale and label color.
  static TextStyle of(
    BuildContext context,
    NativeTextRole role, {
    bool emphasized = false,
  }) {
    final (double size, double line, FontWeight weight, double spacing) = _isIos
        ? switch (role) {
            NativeTextRole.display => (34, 41, FontWeight.w400, 0.4),
            NativeTextRole.headline => (28, 34, FontWeight.w400, 0.38),
            NativeTextRole.title => (17, 22, FontWeight.w600, -0.43),
            NativeTextRole.body => (17, 22, FontWeight.w400, -0.43),
            NativeTextRole.label => (15, 20, FontWeight.w400, -0.23),
            NativeTextRole.caption => (12, 16, FontWeight.w400, 0),
          }
        : switch (role) {
            NativeTextRole.display => (36, 44, FontWeight.w400, 0),
            NativeTextRole.headline => (28, 36, FontWeight.w400, 0),
            NativeTextRole.title => (22, 28, FontWeight.w400, 0),
            NativeTextRole.body => (16, 24, FontWeight.w400, 0.5),
            NativeTextRole.label => (14, 20, FontWeight.w500, 0.1),
            NativeTextRole.caption => (12, 16, FontWeight.w400, 0.4),
          };
    return TextStyle(
      fontSize: size,
      height: line / size,
      letterSpacing: spacing,
      fontWeight: emphasized ? FontWeight.w700 : weight,
      color: NativeColors.of(context).label,
    );
  }
}

/// Corner radii of the platform's shape scale, in logical pixels.
abstract final class NativeShapes {
  /// Chips and small controls.
  static double get small => _isIos ? 10 : 8;

  /// Text fields and menus.
  static double get medium => _isIos ? 14 : 12;

  /// Cards.
  static double get large => _isIos ? 20 : 16;

  /// Sheets and dialogs.
  static double get extraLarge => _isIos ? 32 : 28;

  /// Fully rounded ends.
  static const double full = 9999;
}

/// Durations and curves that match the native transitions.
abstract final class NativeMotion {
  /// Color and opacity changes.
  static const Duration short = Duration(milliseconds: 200);

  /// Small moves and size changes.
  static const Duration medium = Duration(milliseconds: 300);

  /// Pages and sheets.
  static Duration get long => Duration(milliseconds: _isIos ? 420 : 400);

  /// Default curve for things that move.
  static Curve get standard =>
      _isIos ? const Cubic(0.2, 0.9, 0.3, 1) : Curves.easeInOutCubicEmphasized;

  /// [duration], or zero when the user turned animations off.
  static Duration resolve(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

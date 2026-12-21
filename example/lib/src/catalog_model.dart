import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

/// Named accent colors offered in Settings.
const Map<String, Color?> kAccents = <String, Color?>{
  'System': null,
  'Blue': Color(0xFF007AFF),
  'Purple': Color(0xFF8E44EC),
  'Pink': Color(0xFFE91E63),
  'Orange': Color(0xFFE8710A),
  'Green': Color(0xFF1E8E3E),
};

/// Text size choices. Null follows the device.
const Map<String, double?> kTextSizes = <String, double?>{
  'System': null,
  'Small (90%)': 0.9,
  'Large (120%)': 1.2,
  'Extra large (150%)': 1.5,
  'Accessibility (200%)': 2,
};

/// App-wide choices, capabilities, and recorded diagnostics.
class CatalogModel extends ChangeNotifier {
  /// Creates the model and reads the capabilities of [bridge].
  CatalogModel({NativePlatformBridge? bridge}) {
    unawaited(_loadCapabilities(bridge));
  }

  /// Null follows the device.
  Brightness? brightness;

  /// Key into [kAccents].
  String accent = 'System';

  /// Key into [kTextSizes].
  String textSize = 'System';

  /// Null follows the device.
  TextDirection? direction;

  /// Default glass of every component on iOS.
  LiquidGlassThemeData glass = const LiquidGlassThemeData();

  /// Default motion and colors of every component on Android.
  NativeAndroidThemeData android = const NativeAndroidThemeData();

  /// What the native backend supports, once known.
  NativeCapabilities? capabilities;

  /// Most recent first.
  final List<NativeDiagnostic> diagnostics = <NativeDiagnostic>[];

  bool _disposed = false;

  /// Theme for every native component.
  NativeThemeData get theme => NativeThemeData(
    brightness: brightness,
    accentColor: kAccents[accent],
    ios: NativeIosThemeData(glass: glass),
    android: android.copyWith(seedColor: kAccents[accent]),
  );

  Future<void> _loadCapabilities(NativePlatformBridge? bridge) async {
    final result = await NativeUiCapabilities.query(bridge: bridge);
    update(() => capabilities = result);
  }

  /// Applies [change] and rebuilds the app.
  void update(VoidCallback change) {
    if (_disposed) return;
    change();
    notifyListeners();
  }

  /// Keeps the latest 40 diagnostics.
  void record(NativeDiagnostic diagnostic) {
    void add() => update(() {
      diagnostics.insert(0, diagnostic);
      if (diagnostics.length > 40) diagnostics.removeLast();
    });

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => add());
    } else {
      add();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Provides the [CatalogModel] to every page.
class CatalogScope extends InheritedNotifier<CatalogModel> {
  /// Provides [model] to [child].
  const CatalogScope({
    super.key,
    required CatalogModel model,
    required super.child,
  }) : super(notifier: model);

  /// The nearest model; rebuilds the caller when it changes.
  static CatalogModel of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CatalogScope>()!.notifier!;
}

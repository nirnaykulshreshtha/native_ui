import 'dart:io';

/// Returns `true` only when the actual OS process is running on Android or iOS
/// (not macOS/Linux/Windows desktop or headless `flutter test` where
/// `defaultTargetPlatform` is overridden to `TargetPlatform.android`).
bool get isMobileHostPlatform => Platform.isAndroid || Platform.isIOS;

/// Actual host OS name reported by `dart:io`.
String get hostOperatingSystem => Platform.operatingSystem;

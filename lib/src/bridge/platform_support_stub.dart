/// Non-IO (e.g. Web) fallback reporting that native Android/iOS views are absent.
bool get isMobileHostPlatform => false;

/// Host operating system name on non-IO platforms.
String get hostOperatingSystem => 'web';

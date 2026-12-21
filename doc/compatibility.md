# Platform Compatibility & Capabilities

## Target Matrix

| Platform / Mode | Backend Kind (`NativeBackendKind`) | Baseline | Rendering Path |
| :--- | :--- | :--- | :--- |
| **Android** | `compose` | `minSdk` 24+ (Dynamic Color API 31+, Expressive `material3:1.5.0` compiled with `compileSdk 37`) | `ComposeView` + `MaterialExpressiveTheme` via `AndroidViewSurface` |
| **iOS 26.0+ / 26.1+** | `swiftui` | iOS 15.0 deployment target; compiled with Xcode 27 SDK | `UIHostingController` + SwiftUI **Apple Liquid Glass** inside transparent `UiKitView` |
| **iOS 15.0–25.x** | `swiftui` | iOS 15.0+ | Authentic SwiftUI (`bordered`, `borderedProminent`, `plain`, `borderless`) fallbacks |
| **Headless `flutter test`** | `fake` (when injected) / `unsupported` (default) | Host Dart VM | Inject `FakeNativeBridge` / `NativeBridgeScope` (`package:native_ui_kit/testing.dart`), or rely on `NativeRenderPolicy` |
| **Desktop & Web** | `unsupported` | Web / macOS / Windows / Linux | Explicit fallback (`NativeRenderPolicy.nativePreferred` / `fallbackOnly`) or diagnostic error (`nativeOnly`) |

---

## Runtime Capability Flags (`NativeUiCapabilities.query()`)

Use `NativeUiCapabilities.query()` to inspect the active renderer at runtime:

- `backend`: `compose`, `swiftui`, `fake`, or `unsupported`
- `protocolMajor` / `protocolMinor`: Typed Pigeon protocol version (`2.0`)
- `supportedComponents`: Contains every ID in `NativeComponentIds.all`
- `supportedFeatures`:
  - `liquid_glass` (`NativeFeatureFlags.liquidGlass`) — iOS `26.0+`
  - `liquid_glass_style_init` (`NativeFeatureFlags.liquidGlassStyleInit`) — iOS `26.1+` (`GlassButtonStyle(_ glass:)`)
  - `material3` (`NativeFeatureFlags.material3`) — Android Compose M3
  - `material3_expressive` (`NativeFeatureFlags.material3Expressive`) — Android `material3:1.5.0` Expressive shapes & `MotionScheme`
  - `dynamic_color` (`NativeFeatureFlags.dynamicColor`) — Android 12+ (`API 31+`) dynamic color

---

## Verification Scope

- **Automated:** Dart analysis and widget tests for the package and the example; Kotlin unit tests for validation and controlled values; Swift unit tests, run on an iPhone 14 Pro.
- **Seen on an Android 14 emulator:** every page of the example. Also typing, menus, dialogs, pickers, sheets, snackbars, back, dark mode, landscape, right-to-left, and 200% text on selected pages.
- **Seen on an iPhone 14 Pro (Liquid Glass):** every page of the example in dark mode with its starting options. Also a dialog, action sheet, sheet, snackbar, and popover; a collapsing title; a cancelled back swipe; light mode with right-to-left on three pages; and 200% text on about 20 screens.
- **Not verified:**
  - Finger input on the native controls on iOS. The check opened pages and scrolled from code.
  - iOS 15 to 25 fallbacks, Android versions other than 14, and a physical Android phone.
  - VoiceOver and TalkBack.
  - Scrolling performance with many native views.

The plugin's Android manifest declares `android:supportsRtl="true"`, because Android mirrors menus and dialogs only in apps that support it. An app can set its own value.

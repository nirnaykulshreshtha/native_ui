# AGENTS.md — `native_ui_kit`: Native Design System Library for Flutter (iOS Liquid Glass & Android Material 3 Expressive)

> **Audience:** coding agents, LLMs, maintainers, reviewers and contributors.
>
> **Purpose:** this file is the authoritative product and engineering contract for `native_ui_kit`. Read it completely before planning, editing, generating code, changing dependencies or reviewing a pull request. All contributors and agents must follow this architecture and its quality gates.

---

## 0. Mission & Core Concept

Build a production-grade, idiomatic **Flutter UI Design System library (`native_ui_kit`)** that lets Flutter developers build standard Flutter applications using normal Flutter `Widget`s while rendering each platform's genuine, flagship native design system:

- **Zero foreign concepts in Dart:** Developers write ordinary Flutter `Widget` trees (`StatelessWidget`, `StatefulWidget`, `BuildContext`, `InheritedWidget` themes, Flutter `Column`/`Row`/`ListView`/`Scaffold`/`Navigator`, standard `Key`s, and regular Dart callbacks). There is **no** parallel non-widget DSL, no custom AST tree wrapper, and no alien app-architecture paradigm.
- **Genuine SwiftUI + Apple Liquid Glass on iOS:** Every native design element on iOS is rendered by **SwiftUI** (and UIKit integration where system controls require it), with first-class support for **Apple Liquid Glass** (`iOS 26+` `.glassEffect`, `Glass`, `GlassEffectContainer`, `.glass` / `.glassProminent` button styles, Liquid Glass floating tab bars, toolbars, navigation bars, menus, popovers, sheets, and concentric shapes) and **all Liquid Glass & SwiftUI properties**, paired with authentic SwiftUI native behavior on earlier supported iOS versions.
- **Genuine Jetpack Compose + Material 3 Expressive on Android:** Every native design element on Android is rendered by **Jetpack Compose** using **Material 3 and Material 3 Expressive** (expressive shape system & shape morphing, `MotionScheme` spring physics, `MaterialExpressiveTheme`, expressive typography & color roles, `ButtonGroup`, `SplitButton`, `ToggleButton`, `FloatingToolbar`, `FloatingActionButtonMenu`, `LoadingIndicator`, `ContainedLoadingIndicator`, wavy progress indicators, `Carousel`, `AppBar`, `NavigationBar`, `NavigationRail`, `ModalBottomSheet`, etc.) and **all Material 3 / Material 3 Expressive properties**.
- **Shared Flutter ergonomics + full platform-property fidelity:** Cross-platform defaults work seamlessly from a single Flutter codebase, while platform-specific design-system properties (iOS Liquid Glass properties and Android Material 3 Expressive properties) are exposed directly as clean, strongly typed Flutter parameters and theme configurations—never stripped down to a lowest common denominator.

### What this library is NOT

- It is **not** a pure-Dart Flutter Skia/Impeller paint imitation of iOS or Android styling. On Android and iOS, real Jetpack Compose and real SwiftUI render the native components.
- It is **not** a separate non-widget DSL (such as a monolithic `NativeNode` AST wrapped in one screen-wide `PlatformView`) that forces developers to abandon Flutter widgets, Flutter layout, or Flutter navigation.
- It is **not** a lowest-common-denominator wrapper that hides Liquid Glass or Material 3 Expressive features in the name of forced visual uniformity.

### Product promise

A Flutter developer imports `native_ui_kit` and composes standard Flutter `Widget`s in their app—using `NativeTheme` for design tokens and placing `NativeButton`, `NativeButtonGroup`, `NativeSplitButton`, `NativeFloatingToolbar`, `NativeSwitch`, `NativeSlider`, `NativeTextField`, `NativeAppBar`, `NativeTabBar`, `NativeLoadingIndicator`, `NativeBottomSheet`, etc. directly inside any Flutter layout. On **iOS**, those elements render natively with **SwiftUI & Liquid Glass** and expose full Liquid Glass customization. On **Android**, they render natively with **Jetpack Compose & Material 3 Expressive** and expose full Material Expressive customization.

### Meaning of “complete”

“Complete” means comprehensive, well-documented, tested support across the native design elements and properties of iOS (SwiftUI + Liquid Glass) and Android (Jetpack Compose + Material 3 Expressive), with explicit runtime capability reporting (`LiquidGlass`, `Material3Expressive`, OS-version availability) and honest documentation of any OS-gated or platform-specific behaviors.

Never claim full support for a component, property, OS version, or edge case unless it is implemented and covered by tests on the relevant backends.

---

## 1. Non-negotiable architectural principles

1. **Standard Flutter `Widget`s only — no foreign concepts.** Public components are genuine Flutter `Widget`s using `BuildContext`, `Key`, `Theme`/`InheritedWidget` (`NativeTheme`), standard Flutter layout constraints, and standard Dart callbacks. Developers never construct a separate serializable node AST or wrap their app in a mandatory non-widget surface.
2. **Flutter owns app composition, routing, and application state.** Developers compose `native_ui_kit` widgets freely alongside standard Flutter widgets (`Column`, `Row`, `ListView`, `Scaffold`, `Navigator`, `go_router`). Native views own native rendering and transient interaction mechanics, not independent copies of business state.
3. **Genuine native design-system rendering on Android and iOS.** Android renders via Jetpack Compose (Material 3 & Material 3 Expressive); iOS renders via SwiftUI (with Apple Liquid Glass on iOS 26+ and native SwiftUI on earlier supported versions). Never silently substitute pure-Flutter Material/Cupertino widgets on Android or iOS while claiming native rendering.
4. **Full design-system property fidelity.** Support the complete native property sets of both ecosystems—every Liquid Glass property on iOS (glass variant, tint, interactive response, shape, morphing container grouping, bar behavior, prominence) and every Material 3 Expressive property on Android (expressive shapes & morphing, `MotionScheme` springs, container/content color roles, expressive typography, connected/split/toolbar/loading configurations).
5. **Natural Flutter sizing and layout participation.** Native-backed Flutter widgets must support both bounded constraints (`SizedBox`, `Expanded`) and intrinsic/content-measured sizing (`Row`, `Column`, `Wrap`, `Center`) via a loop-safe measurement contract, rather than failing whenever placed in unbounded parent constraints.
6. **Flutter-friendly container & overlay composition.** Where a component hosts arbitrary Flutter `Widget` children (e.g., scaffold body, sheet content, dialog body, card content), Flutter renders those children directly in the primary Flutter engine while native Compose/SwiftUI renders the native chrome, sheets, dialogs, and controls—never flatten arbitrary Flutter widgets or spawn hidden secondary Flutter engines.
7. **Cohesive native grouping where design systems require it.** Composite controls whose native visual/interaction fidelity depends on sibling coordination (such as `NativeButtonGroup`, `NativeSplitButton`, `NativeFloatingToolbar`, `NativeGlassContainer`, `NativeTabBar`, `NativeNavigationBar`, `NativeListSection`, `NativeCarousel`) render their items inside a single native Compose/SwiftUI host so Liquid Glass morphing (`GlassEffectContainer`) and Material Expressive sibling compression/morphing work natively while minimizing platform-view count.
8. **Typed, versioned bridge contracts.** Use Pigeon as the single source of truth for Dart ↔ Kotlin/Swift communication. Never use undocumented channel names, stringly-typed maps without strict schema validation, or `eval`-style payload loading.
9. **State synchronization without drift or echoes.** Every controlled value has a clear owner, revision, and event sequence. Native transient state (IME composition, cursor/selection, active slider drag, spring/glass press state) must never be clobbered by stale Dart echoes.
10. **Performance is a design constraint.** Measure multi-widget platform-view counts, intrinsic measurement passes, Liquid Glass GPU/compositing cost, Compose recomposition, scrolling frame pacing, and memory churn on real devices.
11. **Lifecycle correctness and multi-engine safety.** Rebuilds, route transitions, detach/reattach, hot restart, backgrounding, multi-engine apps, and disposal must never leak views, controllers, callbacks, or compositions.
12. **Accessibility is part of every component contract.** VoiceOver, TalkBack, Dynamic Type / font scaling, Reduce Transparency (critical for Liquid Glass), Reduce Motion (critical for Material Expressive springs & glass morphing), High Contrast, RTL, and localization are mandatory.
13. **Transparent capabilities and explicit non-mobile policy.** Expose runtime capability discovery (`LiquidGlass` availability, `Material3Expressive` availability, OS version, component/property support). Keep behavior on unsupported targets (Web/Desktop) and in `flutter test` explicit, predictable, and documented.
14. **Record architectural decisions.** Add or update an ADR in `doc/adr/` whenever changing a protocol, rendering strategy, dependency baseline, or compatibility contract.

---

## 2. Terminology

Use these terms consistently in code, documentation, and issues:

- **Design Widget (Component):** A public Flutter `Widget` exported by `native_ui_kit` (for example, `NativeButton`, `NativeFloatingToolbar`, `NativeLoadingIndicator`, `NativeTabBar`, `NativeSlider`).
- **Native Theme (`NativeTheme` / `NativeThemeData`):** A standard Flutter `InheritedWidget` carrying shared semantic tokens alongside `LiquidGlassThemeData` (iOS) and `MaterialExpressiveThemeData` (Android).
- **Platform Style / Options:** Strongly typed configuration objects on widgets (e.g., `NativeButtonIosOptions`, `NativeButtonAndroidOptions`, `LiquidGlassStyle`, `MaterialExpressiveStyle`) that expose full platform-specific properties cleanly alongside cross-platform parameters.
- **Native View Host:** The internal platform view backing a Design Widget or cohesive composite widget (`ComposeView` on Android, `UIHostingController` on iOS). This is an internal implementation mechanism, **not** a user-facing concept.
- **Intrinsic Measurement Handshake:** The loop-safe protocol by which a Native View Host reports its natural content size (`sizeThatFits` / Compose `MeasurePolicy`) to Flutter's `RenderBox` layout.
- **Bridge:** The typed Pigeon transport and lifecycle protocol between Dart and Android/iOS.
- **View State Payload:** The typed, versioned Pigeon DTO describing a widget instance's properties, revision, and callback identifiers.
- **Capability:** Runtime discovery of OS version, Liquid Glass support (`iOS 26+`), Material 3 Expressive support, and supported elements/properties.
- **Native Transient State:** Short-lived platform UI mechanics such as active IME composition/selection, cursor blink, pressed/hover states, active drag progress, and spring/glass animations.
- **Application State:** Controlled values owned by Flutter/Dart (text value, toggle state, slider value, selected tab, open/presented state).

Do not use “native” to describe a Flutter-drawn imitation widget.

---

## 3. Repository architecture

Keep one cohesive Flutter plugin repository with clean layer boundaries:

```text
.
├── AGENTS.md
├── README.md
├── CHANGELOG.md
├── LICENSE
├── pubspec.yaml
├── analysis_options.yaml
├── lib/
│   ├── native_ui_kit.dart                 # Curated public Flutter widgets, themes, tokens & capabilities
│   ├── testing.dart                   # Deterministic test renderer & widget-test helpers
│   └── src/
│       ├── theme/                     # NativeTheme, NativeThemeData, LiquidGlassThemeData, MaterialExpressiveThemeData
│       ├── tokens/                    # Shared semantic tokens, colors, typography, shapes, motion, icon tokens
│       ├── widgets/                   # Standard Flutter Widgets grouped by component family:
│       │   ├── foundations/           # Text, RichText, Icon, Image, Divider, GlassContainer
│       │   ├── actions/               # Button, IconButton, ButtonGroup, SplitButton, FAB, FABMenu, FloatingToolbar, Menu
│       │   ├── inputs/                # TextField, SearchBar, TextEditor
│       │   ├── selection/             # Switch, Checkbox, Radio, Slider, RangeSlider, Stepper, SegmentedControl, Picker, Date/TimePicker, Chip
│       │   ├── indicators/            # ProgressIndicator, LoadingIndicator, ContainedLoadingIndicator, Badge, Banner, Snackbar, Tooltip
│       │   ├── containers/            # Card, Section, ListTile, Carousel
│       │   ├── navigation/            # AppBar, NavigationBar, TabBar, NavigationRail, BottomAppBar, NativeScaffold
│       │   └── overlays/              # Dialog, BottomSheet, Popover + imperative showNative* helpers
│       ├── platform/                  # Internal RenderBox / PlatformViewLink / intrinsic-sizing / lifecycle host
│       ├── bridge/                    # Typed Pigeon wrapper, event router, revision/sequence tracking
│       ├── state/                     # Callback registry, focus controller, controlled value sync
│       ├── assets/                    # Flutter asset, image, icon, and font resolution
│       ├── accessibility/             # Semantics mapping & accessibility preferences
│       └── fallback/                  # Explicit policy & adapters for non-mobile targets / tests
├── pigeons/
│   └── native_ui_kit_api.dart             # Pigeon source of truth (typed per-view bridge)
├── android/
│   └── src/main/kotlin/.../
│       ├── plugin/                    # Engine attach/detach, ActivityAware, PlatformView factory
│       ├── host/                      # ComposeView host, ViewTree owners, intrinsic measurement, ViewCompositionStrategy
│       ├── theme/                     # MaterialExpressiveTheme, MotionScheme, expressive shapes/colors/typography
│       ├── components/                # Compose Material 3 & Expressive component renderers by family
│       ├── state/                     # Per-engine ViewRegistry, transient input/drag state
│       ├── renderer/                  # Payload validation & capability reporting
│       └── assets/                    # Asset, Material Symbol/vector, font, bounded image cache
├── ios/
│   └── native_ui_kit/Sources/native_ui_kit/
│       ├── Plugin/                    # Engine registration, UIScene-safe lifecycle, PlatformView factory
│       ├── Host/                      # Retained UIHostingController, intrinsic sizing, Liquid Glass transparency/compositing
│       ├── Theme/                     # Liquid Glass modifiers, GlassEffectContainer, environment propagation
│       ├── Components/                # SwiftUI + Liquid Glass component views by family
│       ├── State/                     # Per-engine ViewRegistry, transient input/drag state
│       ├── Renderer/                  # Payload validation & capability reporting
│       └── Assets/                    # Asset, SF Symbols + symbol effects, font, bounded image cache
├── test/                              # Dart widget, theme, sizing, protocol, and capability unit tests
├── integration_test/                  # On-device / simulator end-to-end Flutter + native tests
├── example/                           # Standard Flutter showcase app demonstrating all elements & platform properties
├── tool/                              # Code generation, verification, and CI scripts
├── doc/
│   ├── architecture.md
│   ├── component-catalog.md
│   ├── protocol.md
│   ├── compatibility.md
│   ├── performance.md
│   ├── accessibility.md
│   ├── troubleshooting.md
│   └── adr/
└── .github/workflows/
```

### Structure rules

- Keep public Dart widgets and theme classes clean and separate from Pigeon transport DTOs and native implementation details.
- Never hand-edit generated Pigeon bindings.
- Group native implementations by component family; do not put all components into one monolithic `PlatformView` class or giant switch file.
- Keep dependencies minimal and intentional. Do not add third-party Dart state management, routing, or animation frameworks.
- Only support Android and iOS targets explicitly; do not silently pretend Web/Desktop/macOS/visionOS have native rendering without dedicated implementation and capability support.

---

## 4. Flutter Widget & Native Rendering Architecture

### 4.1 Zero foreign concepts — idiomatic Flutter `Widget` API

Every public component in `native_ui_kit` is a real Flutter `Widget` (or standard Flutter `showNative*` overlay function). A developer uses `native_ui_kit` exactly like any other Flutter UI library:

```dart
NativeTheme(
  data: NativeThemeData(
    ios: LiquidGlassThemeData(
      interactive: true,
      tint: Colors.blue,
    ),
    android: MaterialExpressiveThemeData(
      motionScheme: MaterialMotionScheme.expressive,
      useDynamicColor: true,
    ),
  ),
  child: Scaffold(
    appBar: NativeAppBar(title: 'Settings'),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        NativeButton(
          label: 'Continue',
          variant: NativeButtonVariant.prominent,
          ios: const NativeButtonIosOptions(
            style: NativeIosButtonStyle.glassProminent,
            controlSize: NativeControlSize.large,
          ),
          android: const NativeButtonAndroidOptions(
            shapeVariant: NativeExpressiveShape.pill,
          ),
          onPressed: onContinue,
        ),
        const SizedBox(height: 12),
        NativeSwitch(
          value: enabled,
          onChanged: (v) => setState(() => enabled = v),
        ),
        // Standard Flutter widgets work right next to native_ui_kit widgets:
        const Text('Managed seamlessly in Flutter layout'),
      ],
    ),
    bottomNavigationBar: NativeNavigationBar(
      selectedIndex: tabIndex,
      onDestinationSelected: (i) => setState(() => tabIndex = i),
      destinations: const [
        NativeNavigationDestination(icon: NativeIconToken.home, label: 'Home'),
        NativeNavigationDestination(icon: NativeIconToken.search, label: 'Search', isSearch: true),
      ],
    ),
  ),
)
```

*(Illustrative API shape; exact parameter names are defined and frozen per component contract in `doc/component-catalog.md`.)*

Key developer guarantees:
- Works inside standard Flutter `Scaffold`, `Column`, `Row`, `Wrap`, `ListView`, `CustomScrollView`, `Stack`, `Navigator`, and `go_router`.
- Uses standard Flutter `Key?`, `Color`, `EdgeInsetsGeometry`, `VoidCallback`, `ValueChanged<T>`, `FocusNode` / `NativeFocusController`, and `BuildContext` inheritance (`NativeTheme.of(context)`, `Directionality`, `Localizations`, `MediaQuery`, `Theme`).
- Requires **no** `AdaptiveNativeSurface` wrapper and **no** `NativeNode` data DSL.

### 4.2 How native views back Flutter widgets

Under the hood, each native component widget manages a keyed native view instance (`ComposeView` on Android, `UIHostingController` on iOS) via Flutter's platform-view integration (`PlatformViewLink` / `AndroidViewSurface` / `UiKitView`):

1. **Atomic native controls:** Self-contained interactive controls (`NativeButton`, `NativeIconButton`, `NativeSwitch`, `NativeCheckbox`, `NativeSlider`, `NativeRangeSlider`, `NativeTextField`, `NativeSearchBar`, `NativeDatePicker`, `NativeTimePicker`, `NativeLoadingIndicator`, `NativeChip`, etc.) each manage their own lightweight native view host and report intrinsic size to Flutter.
2. **Cohesive native groups / chrome:** Multi-part components whose signature design-system behavior depends on native sibling coordination MUST host their items inside **one** shared native host rather than splitting every sub-item into separate platform views:
   - iOS `NativeGlassContainer` (`GlassEffectContainer` morphing/blending adjacent glass shapes).
   - Android `NativeButtonGroup` / `NativeSplitButton` / `NativeFloatingToolbar` / `NativeFloatingActionButtonMenu` (coordinated Material Expressive shape morphing, spacing, overflow, and sibling compression).
   - `NativeSegmentedControl`, `NativeRadioGroup`, `NativeTabBar`, `NativeNavigationBar`, `NativeNavigationRail`, `NativeAppBar`, `NativeCarousel`, `NativeSection` / grouped settings lists.
3. **Hybrid Flutter-content + Native-chrome components:** When a component wraps arbitrary Flutter `Widget` children—such as `NativeScaffold` (`body`), `NativeCard` (`child`), `NativeBottomSheet` / `showNativeBottomSheet` (`builder`/`child`), or `NativeDialog` (`content`)—Flutter renders the arbitrary `Widget` content directly in the main Flutter engine while native Compose/SwiftUI renders the native chrome, modal presentation container, interactive glass/expressive bars, and transitions.
   - **Never** silently drop or replace a Flutter `Widget` child.
   - **Never** spawn hidden secondary Flutter engines to place Flutter inside native view hierarchies.
   - If a specific native container requires purely native rendering for platform-specific visual features (e.g., an iOS Liquid Glass `TabView` accessory or SwiftUI inset-grouped list with native swipe actions), expose structured native slot/item APIs on that specialized component rather than pretending arbitrary Flutter `Widget`s can be translated to SwiftUI/Compose.

### 4.3 Intrinsic sizing & Flutter `RenderBox` layout contract

Because developers drop `native_ui_kit` widgets into `Row`, `Column`, `Wrap`, `Center`, `ListTile`, and `AppBar` without wrapping every widget in a fixed `SizedBox`, native-backed widgets **must** measure cleanly:

- **Bounded vs. Unbounded constraints:**
  - When Flutter provides tight/bounded dimensions (e.g., `SizedBox(width: 200, height: 48)` or `double.infinity` width inside a `Column`), the native view respects those constraints.
  - When either axis is unconstrained (e.g., `NativeButton` inside a `Row` or `Center`), the Flutter `RenderBox` uses an explicit intrinsic-size measurement contract:
    1. Immediately provides a deterministic non-zero layout estimate (`minimum` / placeholder size or cached measurement) so Flutter layout never fails with unbounded assertions.
    2. Measures the true native intrinsic size on the platform (`UIHostingController.sizeThatFits(in:)` on iOS; Compose `SubcomposeLayout` / `View.measure` with constrained/unconstrained `MeasureSpec` on Android) with the current constrained axis (e.g., wrapping text width when maxWidth is bounded!).
    3. Reports size updates back to Dart cleanly with epsilon filtering (`>= 0.5px` change), revision tagging, and layout-feedback-loop protection (never oscillating infinitely between Flutter constraints and native size).
- **Platform-specific sizing policies:** Support standard sizing behaviors cleanly (e.g., shrink-wrap/fitted, fill-width, automatic/flexible, SwiftUI `.buttonSizing`, Android M3 Expressive button sizes `xSmall`..`xLarge`).

### 4.4 Platform-view composition & Liquid Glass compositing

- **iOS (`UiKitView` + Liquid Glass transparency):**
  - `UIHostingController.view.backgroundColor` and container `UIView.backgroundColor` **must** be `.clear` (`isOpaque = false`) unless an explicit opaque background is configured.
  - Verify on physical iOS 26+ hardware that Liquid Glass (`.glassEffect`, `.glass`, `.glassProminent`, floating `UITabBar` / toolbars) properly samples/refracts underlying Flutter `Metal` layers and native sibling views without opaque backing artifacts, clipping bugs, or blur cutoff.
  - Group sibling glass controls using `NativeGlassContainer` (`GlassEffectContainer(spacing:)`) so glass surfaces merge and morph organically and share compositing passes rather than stacking independent GPU blur passes.
- **Android (`AndroidViewSurface` composition modes):**
  - Default to `PlatformViewsService.initSurfaceAndroidView` (Texture-Layer Hybrid Composition / TLHC, with Flutter's automatic fallback where required), while supporting per-widget or theme-level override (`AndroidCompositionMode.expensiveHybrid`) when shadows, overlapping Flutter layers, or hardware-accelerated effects require it.
  - Document and benchmark clipping, elevation shadows, Material Expressive ripple bounds, and z-order behavior for both modes.

### 4.5 Behavior on unsupported platforms & test environments

- On **Android** and **iOS**, native rendering is the default and standard path.
- If a requested native capability is unavailable on an older OS version (e.g., Liquid Glass on iOS 15–25, or an Android API 24–30 device without Android 12 dynamic color), the **native backend itself** renders the documented native platform fallback (SwiftUI materials/bordered controls on iOS; standard Material 3 Compose components on Android) and reports accurate capability flags.
- On **non-mobile targets** (Web, macOS, Windows, Linux) or in **`flutter test` widget tests** without a host platform view:
  - Expose a clean configurable `NativeRenderPolicy` (defaulting sensibly at the app/theme level or per-widget, with `FakeNativeRenderer` / `NativeTestHarness` for deterministic unit and widget testing) so standard Flutter widget tests run cleanly without crashing.
  - Never claim Web/Desktop rendering is native Compose/SwiftUI; report non-native fallback explicitly via diagnostics and capability APIs.

---

## 5. Platform Design Systems — Complete Native Support

### 5.1 iOS — Swift + SwiftUI + Apple Liquid Glass

The iOS backend must represent **Apple's SwiftUI & Liquid Glass design language** authentically and completely:

- **Host & Concurrency Rules:**
  - Implement a `FlutterPlatformView` strongly retaining a `UIHostingController` for the full view lifetime (never discard or create temporary hosting controllers).
  - Isolate all UI/SwiftUI state updates on `@MainActor`. Never mutate SwiftUI observable state from background threads.
  - Support modern Flutter iOS embedding (`FlutterImplicitEngineDelegate` / `UIScene` / Swift Package Manager & CocoaPods dual layout) without deprecated `AppDelegate`-only assumptions.
  - Coordinate view controller containment cleanly without retaining strong back-references to `hostViewController` (prevent retain cycles).

- **Apple Liquid Glass Capabilities & Properties (`#available(iOS 26.0, *)`):**
  Every relevant component must expose and faithfully render native Liquid Glass APIs and properties when running on iOS 26+:
  - **`Glass` surface configuration:**
    - Variants: `.regular`, `.clear`, `.identity` (where applicable).
    - Tint color: `.tint(Color?)` supporting semantic/accent or custom `Color`.
    - Interactive touch response: `.interactive(Bool)` so touch/pointer gestures produce native fluid shimmer, bounce, and specular highlight.
    - Shapes & concentric geometry: `.capsule`, `.circle`, `.rect(cornerRadius:)`, concentric/container-relative shapes.
  - **`GlassEffectContainer` & Morphing:**
    - Expose `NativeGlassContainer` wrapping `GlassEffectContainer(spacing:)` plus `.glassEffectID(_:in:)` namespace coordination so grouped glass buttons, toolbars, segmented controls, and morphing states blend and transition fluidly.
  - **Liquid Glass Button & Control Styles:**
    - `.buttonStyle(.glass)` and `.buttonStyle(.glassProminent)` alongside `.automatic`, `.plain`, `.bordered`, `.borderedProminent`, `.borderless`.
    - `.buttonBorderShape(.capsule / .circle / .roundedRectangle(radius:) / .automatic)`.
    - `.controlSize(.mini / .small / .regular / .large / .extraLarge)`.
    - `.buttonSizing(.automatic / .fitted / .flexible)` and `.buttonRepeatBehavior(.automatic / .enabled / .disabled)`.
    - `ButtonRole` (`.destructive`, `.cancel`, standard).
  - **Liquid Glass Chrome, Bars & Presentations:**
    - Floating Liquid Glass `TabView` / `UITabBar` with `Tab(role: .search)` separation, tab badges, and scroll minimization (`tabBarMinimizeBehavior`) / bottom accessory support where applicable.
    - Liquid Glass navigation bar & floating toolbar pill clusters (`ToolbarItem` / `ToolbarItemGroup` / `ToolbarSpacer`).
    - Liquid Glass `Menu`, context menus, `.popover`, `.sheet` (`.presentationDetents`, `.presentationCornerRadius`, `.presentationDragIndicator`, `.presentationBackground`, `.interactiveDismissDisabled`), and floating glass `Snackbar`/toast surfaces.
  - **Other SwiftUI Native Elements & Properties:**
    - `Toggle` (`.switch`, `.button`, `.checkbox` styles), `Slider` (continuous & stepped/ticked), `Picker` (`.menu`, `.wheel`, `.segmented`, `.inline`, `.palette`), `DatePicker` (`.compact`, `.graphical`, `.wheel`, date/hour-minute modes), `Stepper`, `TextField` / `SecureField` / multiline `TextField(axis: .vertical)` (keyboard types, submit labels, autocapitalization, autocorrection), `ProgressView` (`.circular`, `.linear`), `Gauge` (where exposed), `ContentUnavailableView` (iOS 17+).
    - **SF Symbols:** All semantic icon tokens map to authentic SF Symbols with support for symbol rendering modes (`monochrome`, `hierarchical`, `palette`, `multicolor`), weights/scales, and symbol effects (`.symbolEffect` bounce, pulse, variableColor, replace on iOS 17+).
  - **System Appearance & Older iOS Compatibility:**
    - Gate iOS 26+ Liquid Glass APIs, iOS 17+ `.symbolEffect`/`.scrollTargetBehavior(.viewAligned)`, and iOS 16+ `NavigationStack`/`.presentationDetents` cleanly with compile-time + runtime `#available` checks.
    - On iOS 15–25, map Liquid Glass properties cleanly to native SwiftUI materials (`.ultraThinMaterial`, `.thinMaterial`, `.regularMaterial`), `.bordered` / `.borderedProminent`, and standard UIKit/SwiftUI bars so the experience remains 100% native.
    - Respect Dynamic Type, Bold Text, Increase Contrast, **Reduce Transparency** (`UIAccessibility.isReduceTransparencyEnabled` / `@Environment(\.accessibilityReduceTransparency)`), **Reduce Motion** (`@Environment(\.accessibilityReduceMotion)`), Light/Dark appearance, RTL, and locale.

### 5.2 Android — Kotlin + Jetpack Compose + Material 3 Expressive

The Android backend must represent **Google's Jetpack Compose Material 3 & Material 3 Expressive design system** authentically and completely:

- **Compose Dependency & Version Strategy:**
  - Pin a stable AndroidX Compose BOM and `androidx.compose.material3:material3` release (such as Material 3 `1.5.0+` / corresponding stable Compose BOM) that publicly ships **Material 3 Expressive** APIs and components (`MaterialExpressiveTheme`, `MotionScheme`, `ButtonGroup`, `SplitButton`, `LoadingIndicator`, `ContainedLoadingIndicator`, `HorizontalFloatingToolbar`, `VerticalFloatingToolbar`, `FloatingActionButtonMenu`, expressive `ButtonDefaults.shapes()`, etc.).
  - Document the exact pinned BOM, `compileSdk`, Kotlin version, and any `@OptIn(ExperimentalMaterial3ExpressiveApi::class)` usage explicitly in `doc/compatibility.md` and an ADR. Never silently omit Material Expressive features when a supported stable BOM provides them.

- **Material 3 Expressive Theme, Motion, Shape & Color Properties:**
  - **`MaterialExpressiveTheme` / `MaterialTheme`:**
    - Full support for **`MotionScheme`** (`MotionScheme.expressive()` and `MotionScheme.standard()`, including spatial & effects spring parameters) across components and state transitions.
    - **Expressive Color Roles & Dynamic Color:** `dynamicLightColorScheme` / `dynamicDarkColorScheme` on Android 12+ (`API 31+`) with fallback light/dark schemes on API 24–30, supporting full M3 roles (`primary`, `onPrimary`, `primaryContainer`, `onPrimaryContainer`, `secondary*`, `tertiary*`, `surface`, `surfaceContainerLowest..Highest`, `outline`, `outlineVariant`, `error*`) and custom brand seed/override themes.
    - **Expressive Shapes & Shape Morphing:** Support standard and expressive corner families (rounded & cut where exposed), M3 shape scale (`extraSmall` through `extraLargeIncreased`, `full`/pill), and **state-driven shape morphing** (e.g., pill ↔ rounded rectangle on press/check/toggle in expressive buttons, icon toggle buttons, and connected button groups).
    - **Expressive Typography:** Full M3 emphasized & standard typography scale (`display*`, `headline*`, `title*`, `body*`, `label*`) respecting Android `sp` font scaling and variable font weights where supported.

- **Material 3 & Expressive Components & Properties:**
  - **Actions & Expressive Groups:**
    - `Button`, `FilledTonalButton`, `ElevatedButton`, `OutlinedButton`, `TextButton` with all expressive size tiers (`xSmall`, `small`, `medium`, `large`, `xLarge`), `ButtonDefaults.shapes()` morphing shapes, icon slots, loading state, and color overrides.
    - `IconButton`, `FilledIconButton`, `FilledTonalIconButton`, `OutlinedIconButton`, and **toggleable shape-morphing `IconToggleButton` / `ToggleButton`**.
    - **`ButtonGroup`** (standard expanding/compressing button groups with overflow support) and **connected button groups** (`SingleChoice` / `MultiChoice` segmented/connected groups).
    - **`SplitButtonLayout`** (`LeadingButton` + `TrailingButton` with dropdown menu integration and expressive shape morphing).
    - **`FloatingActionButton`**, `SmallFloatingActionButton`, `LargeFloatingActionButton`, `ExtendedFloatingActionButton`, and **`FloatingActionButtonMenu`** (`ToggleFloatingActionButton` + expanding menu items).
    - **`HorizontalFloatingToolbar` & `VerticalFloatingToolbar`** (vibrant & standard color variants, docked/floating layout, scroll collapse/exit behavior, optional attached FAB).
  - **Indicators & Feedback:**
    - **`LoadingIndicator` & `ContainedLoadingIndicator`** (expressive polygon-morphing indeterminate loaders with custom color/container/polygon sequence support).
    - **`LinearProgressIndicator` & `CircularProgressIndicator`** including **wavy** / expressive track variants (`LinearWavyProgressIndicator`, `CircularWavyProgressIndicator` where available in M3 1.5+).
    - `Badge` / `BadgedBox`, `Snackbar`, inline banners, `Tooltip` (`PlainTooltip`, `RichTooltip`).
  - **Inputs & Selection:**
    - `OutlinedTextField` & `TextField` (supporting text, error state, prefix/suffix, leading/trailing icons, keyboard options/actions, IME composition sync, secure entry), `SearchBar` / `DockedSearchBar`, `Switch` (with optional thumb icons), `Checkbox` (including tri-state where configured), `RadioButton`, `Slider` & `RangeSlider` (using `SliderState` / `RangeSliderState` in M3 1.5+, track/thumb customization, steps/ticks), `ExposedDropdownMenuBox`, `DatePicker` / `DateRangePicker` / `DatePickerDialog`, `TimePicker` / `TimeInput`, `AssistChip` / `FilterChip` / `InputChip` / `SuggestionChip`.
  - **Navigation, Chrome, Containment & Modals:**
    - `TopAppBar`, `CenterAlignedTopAppBar`, `MediumTopAppBar`, `LargeTopAppBar`, `TwoRowsTopAppBar`, `FlexibleBottomAppBar` (scroll behavior, subtitle support, actions).
    - `NavigationBar` / `ShortNavigationBar` (vertical & horizontal item layouts), `NavigationRail` / `WideNavigationRail` (collapsible modal/standard rail), `PrimaryTabRow`, `SecondaryTabRow`, `PrimaryScrollableTabRow`, `SecondaryScrollableTabRow`.
    - `HorizontalCenteredHeroCarousel`, `HorizontalMultiBrowseCarousel`, `HorizontalUncontainedCarousel`.
    - `Card` / `ElevatedCard` / `OutlinedCard`, `ListItem` (1/2/3-line, overline, leading/trailing slots), `ModalBottomSheet` (detents/skipPartiallyExpanded, drag handle, predictive back), `AlertDialog`, `DropdownMenu`.

- **Host & Lifecycle Rules:**
  - Host each Compose surface inside a `ComposeSurfaceContainer` (`FrameLayout` + `ComposeView`) that detects missing `ViewTreeLifecycleOwner` and `ViewTreeSavedStateRegistryOwner` (common in `FlutterActivity` and Texture-Layer Hybrid Composition contexts) and installs surface-owned fallback owners bridged cleanly to the Activity lifecycle when available.
  - Use an intentional `ViewCompositionStrategy` tied to explicit `PlatformView.dispose()` so transient detach/reattach keeps state intact while `dispose()` deterministically tears down compositions without leaks.
  - Marshal all Compose state mutations onto the Android main thread (`Dispatchers.Main.immediate` / main looper).
  - Support Android predictive back (`PredictiveBackHandler` / `BackHandler`) when active modals/sheets/navigation chrome own back dismissal.
  - Respect `Settings.Global.ANIMATOR_DURATION_SCALE` (Reduce Motion -> disable/simplify expressive spring & morph animations), `LocalLayoutDirection` (RTL), `LocalDensity.fontScale`, and system dark/light/dynamic color configuration changes.

### 5.3 Multi-engine & plugin lifecycle

Flutter apps may run multiple Flutter engines or recreate engines on hot restart / background restore:
- Scope all registries, `ViewRegistry`, `NativeAssetLoader`, image caches, and Pigeon handlers strictly to each engine's plugin instance—never process-wide mutable singletons.
- Key native view instances by `(engineId, viewId)` or equivalent collision-safe per-engine identifier.
- Detach must dispose only resources owned by that engine instance; registration must be idempotent.
- Test engine attach, detach, reattach, and two simultaneous active engines.

---

## 6. Public Dart API, Theming & Component Model

### 6.1 Public API design rules

1. **Every component is a Flutter `Widget`** (`StatelessWidget` / `StatefulWidget` or explicit `showNative*` overlay function).
2. **Standard Flutter types everywhere:** Use Flutter `Key?`, `Color?`, `EdgeInsetsGeometry?`, `VoidCallback?`, `ValueChanged<T>?`, `Widget?` (for Flutter-hosted slots), `FocusNode` / `NativeFocusController`, and `TextDirection`. Never require internal integer color encodings (`int colorArgb`) or custom key wrappers in the public API.
3. **Immutable declarative props + clean enums/value objects:** Avoid dozens of unstructured top-level booleans. Group related options into semantic enums and typed configuration objects.
4. **Shared semantics + complete platform options:**
   - Core parameters express shared intent cleanly across Android and iOS (`label`, `variant`, `enabled`, `loading`, `onPressed`, `value`, `onChanged`).
   - Platform-specific parameters are exposed through strongly typed, well-documented option objects on widgets and themes:
     - `ios`: e.g., `NativeButtonIosOptions` / `LiquidGlassStyle` (all Liquid Glass and SwiftUI modifiers).
     - `android`: e.g., `NativeButtonAndroidOptions` / `MaterialExpressiveStyle` (all Material 3 Expressive sizes, shapes, motion schemes, color roles, and Compose modifiers).
5. **Cascading `NativeTheme` (`InheritedWidget`):**
   - `NativeTheme` provides app-wide and subtree defaults for shared semantic tokens, `LiquidGlassThemeData` (iOS defaults), and `MaterialExpressiveThemeData` (Android defaults), automatically inheriting brightness/locale/directionality from ambient `Theme`, `MediaQuery`, `Localizations`, and `Directionality` when not explicitly overridden.
6. **Curated exports:** Public `package:native_ui_kit/native_ui_kit.dart` exports only widgets, themes, tokens, capabilities, diagnostics, and focus/controller helpers—never Pigeon DTOs (`Wire*`), internal view-host classes, or platform-channel internals.

### 6.2 Component families to support

Build the catalogue systematically across all native design system families:

- **Foundations & Tokens:** `NativeTheme`, `NativeText`, `NativeRichText`, `NativeIcon` (SF Symbols + Material Symbols), `NativeImage`, `NativeDivider`, `NativeGlassContainer` (iOS `GlassEffectContainer` / Material expressive surface group), semantic typography, shape, motion, and color tokens.
- **Actions & Expressive Toolbars:** `NativeButton`, `NativeIconButton`, `NativeToggleButton`, `NativeButtonGroup` (standard & connected), `NativeSplitButton`, `NativeFloatingActionButton`, `NativeFloatingActionButtonMenu`, `NativeFloatingToolbar` (horizontal & vertical), `NativeMenu`, `NativeLink`.
- **Text & Input:** `NativeTextField`, `NativeSearchBar`, `NativeTextEditor` (multiline), validation/helper text, secure entry, focus & keyboard control.
- **Selection & Pickers:** `NativeSwitch`, `NativeCheckbox`, `NativeRadioGroup`, `NativeSegmentedControl`, `NativeSlider`, `NativeRangeSlider`, `NativeStepper`, `NativePicker`, `NativeDatePicker`, `NativeDateRangePicker`, `NativeTimePicker`, `NativeChip`.
- **Feedback & Expressive Indicators:** `NativeLoadingIndicator` & `NativeContainedLoadingIndicator` (M3 Expressive morphing / iOS native spinner), `NativeProgressIndicator` (linear/circular/wavy), `NativeBadge`, `NativeBanner`, `NativeSnackbar`, `NativeTooltip`.
- **Containment & Collections:** `NativeCard`, `NativeSection`, `NativeListTile`, `NativeCarousel` (M3 Hero/MultiBrowse/Uncontained & iOS `viewAligned` scroll paging).
- **Navigation & Chrome:** `NativeAppBar` (standard, center-aligned, medium, large, two-row), `NativeBottomAppBar`, `NativeNavigationBar`, `NativeTabBar`, `NativeNavigationRail` (standard & wide/modal), `NativeScaffold` (Flutter body + native Liquid Glass / Material Expressive bars & toolbars).
- **Presentations & Modals:** `NativeDialog` / `showNativeDialog`, `NativeBottomSheet` / `showNativeBottomSheet`, `NativePopover`, `NativeContextMenu`.

### 6.3 Component contract checklist

Before marking any component complete, define and document all 14 contract items in `doc/component-catalog.md`:

1. Public Flutter `Widget` signature and defaults.
2. Exact native mapping on **iOS (SwiftUI + Liquid Glass)** and **Android (Jetpack Compose + Material 3 Expressive)**.
3. Complete list of shared props, iOS Liquid Glass / SwiftUI props, and Android Material Expressive props.
4. Child/slot behavior (atomic native view vs. cohesive native group vs. hybrid Flutter-widget slot).
5. Intrinsic & constrained sizing behavior on both platforms.
6. Controlled value ownership, imperative helpers (if any), and callback ordering/frequency.
7. Native accessibility role, label/value/hint, traversal, Reduce Transparency, and Reduce Motion behavior.
8. Focus, keyboard, IME, and selection behavior (if input-related).
9. Theme inheritance (`NativeTheme`, `Dynamic Type` / `fontScale`, `Dynamic Color`, Light/Dark, RTL, Locale).
10. OS-version gating & native fallback behavior (e.g., iOS 26+ Liquid Glass -> iOS 15–25 SwiftUI materials; Android API 31+ dynamic color -> API 24–30 color scheme).
11. Compositing & gesture arbitration behavior (transparency/refraction on iOS; TLHC vs Hybrid Composition on Android).
12. Tests on Dart, Android, and iOS covering state sync, sizing, lifecycle, and accessibility.
13. Interactive showcase page in `example/` inspecting all key cross-platform and platform-specific properties.
14. Documented limitations and known platform differences.

---

## 7. State, Event & Input Synchronization

### 7.1 Ownership model

- **Flutter/Dart owns application-visible controlled state** (`value`, `text`, `selectedIndex`, `selectedValues`, `open`, `enabled`, etc.).
- **Native platforms own ephemeral transient UI mechanics:** cursor & selection offsets, IME composing/marked-text ranges, press/hover ripples, spring physics, Liquid Glass interactive specular/touch deformations, and in-progress drag gestures.
- Native transient state commits to Dart via explicit typed events and reconciles cleanly when Dart rebuilds. Never keep two independent sources of truth for business state.

### 7.2 Identity, revision, and stale-event rules

Every view-state update sent to native carries:
- Protocol major/minor version.
- Engine ID and unique view instance ID (`viewId`).
- View instance generation (`generation`) and monotonic update `revision`.
- Typed component props & opaque callback/action IDs (registered per widget state instance; never serialize closures).

Every event sent from native to Dart carries:
- `engineId`, `viewId`, `generation`, and originating `revision`.
- Monotonically increasing `eventSequence` per view instance.
- Active `actionId` and typed event payload.

Rules:
- Ignore and log diagnostics for events arriving for disposed views, stale generations, outdated `eventSequence`, or removed callbacks.
- Never allow an out-of-order native response to overwrite a newer programmatic Dart change.

### 7.3 Text input & IME correctness

Text fields (`NativeTextField`, `NativeSearchBar`, `NativeTextEditor`) require composition-aware reconciliation:
- Preserve cursor position, selection range, and active IME composing/marked text (`TextFieldValue` on Compose; `UITextInput`/SwiftUI field state on iOS) across normal typing keystrokes.
- Track `ackedEventSequence` (echo detection): if an incoming Dart rebuild reflects an older keystroke echo while newer native typing is still in flight, native keeps its current buffer, cursor, and IME composition intact. If Dart genuinely changed `value` programmatically (clear, format, reset, initial load), native applies the external update cleanly and clamps selection.
- Test: CJK IME composition, emoji/grapheme clusters, autocorrect/capitalization, secure entry toggle, maxLength, multiline sizing, RTL/bidi text, hardware keyboards, programmatic focus/unfocus, and Cut/Copy/Paste menus.

### 7.4 Continuous controls & backpressure

- Separate `onChangeStart`, `onChanged`, and `onChangeEnd` for continuous controls (`NativeSlider`, `NativeRangeSlider`).
- Coalesce/throttle high-frequency drag updates where appropriate while **never** dropping discrete commits (`onChangeEnd`, `onSubmitted`, `onPressed`, `onDismiss`, `onSelected`).
- Never stream per-frame animation ticks across the Pigeon bridge; springs (Material Expressive `MotionScheme`) and fluid morphing (Liquid Glass) execute 100% natively.

---

## 8. Typed Bridge & Wire Protocol

### 8.1 Pigeon contract

- Keep `pigeons/native_ui_kit_api.dart` as the single source of truth with pinned Pigeon version and deterministic codegen in CI.
- Scope `HostApi` and `FlutterApi` to each engine's `BinaryMessenger`.
- Organize Pigeon DTOs around **per-view-host component payloads** (e.g., `createOrUpdateView`, `disposeView`, `measureView`, `sendCommand`, `getCapabilities`, and `FlutterApi` `onEvent`, `onMeasuredSizeChanged`, `onDiagnostic`), avoiding recursive arbitrary-depth tree DTOs and avoiding monolithic screen-tree snapshots.
- Keep payloads bounded and validated at the native boundary (string limits, numeric bounds, valid enum ranges, bounded in-memory image bytes).
- Never use blocking synchronous platform calls for routine rendering updates.

### 8.2 Structured errors & diagnostics

Emit typed, structured `NativeDiagnostic` entries for:
- `unsupportedPlatform` / `unsupportedCapability` / `unsupportedProtocol`
- `invalidPayload` / `unknownViewOrStaleEvent`
- `bridgeFailure` / `rendererFailure` / `lifecycleMisuse`
- `measurementFailure` / `assetResolutionFailure`

Never log sensitive user input (passwords, text field contents, private URLs/tokens).

---

## 9. Assets, Icons, Fonts, Colors & Typography

- **Images:** Support bundled Flutter assets (resolved via platform asset manifest/registrar including package assets and density variants), HTTP/HTTPS URLs (cancellable off-thread loading with memory-bounded `LruCache` / `NSCache` + memory-pressure eviction), sandboxed local files, and bounded in-memory bytes (`<= 2 MiB`).
- **Icons:** Provide a rich semantic icon token catalogue (`NativeIconToken`) mapped to **SF Symbols** on iOS (supporting rendering modes, weights, and `.symbolEffect` animations) and **Material Symbols / Material Icons** on Android, plus documented support for custom bundled vector/image icon assets. Do not attempt to translate arbitrary Flutter `IconData` font code points across platforms.
- **Colors:** Accept standard Flutter `Color` objects in Dart and preserve color space/alpha accurately when translating to Compose `Color` and SwiftUI `Color` (`sRGB` / `Display P3` awareness). Default to each platform's dynamic/system color roles (`MaterialExpressiveTheme` / Dynamic Color on Android; semantic SwiftUI/system colors & adaptive tints on iOS).
- **Fonts & Typography:** Use native system typography and Dynamic Type / `sp` scaling by default; support explicit registration and resolution of bundled custom Flutter fonts on both native renderers, as well as Material Expressive emphasized/variable typography roles.

---

## 10. Layout, Gestures, Keyboard, Navigation & Modals

- **Layout & Intrinsic Sizing:** Native widgets support natural intrinsic sizing, minimum touch targets (`48dp` Android, `44pt` iOS), dynamic resizing, rotation, split-screen, foldables, and RTL mirroring. Do not double-apply safe-area insets between Flutter `Scaffold`/`SafeArea` and native bars.
- **Gestures:** Configure `gestureRecognizers` and hit-test policies cleanly so native horizontal carousels, sliders, menus, and buttons work reliably inside Flutter `ListView`, `PageView`, `CustomScrollView`, and route transitions without touch-stealing bugs.
- **Keyboard & Focus:** Coordinate Flutter `MediaQuery.viewInsets` and native keyboard avoidance (`imePadding` / `.ignoresSafeArea(.keyboard)`) so inputs are neither hidden nor double-padded. Synchronize `NativeFocusController` / focus state cleanly on disposal.
- **Navigation & Modals:**
  - Flutter `Navigator` / `go_router` remains the app-level routing authority by default; native `NativeAppBar`, `NativeNavigationBar`, `NativeTabBar`, and `NativeNavigationRail` integrate directly into Flutter screens and `NativeScaffold`.
  - Native modals (`NativeDialog`, `NativeBottomSheet`, `NativePopover`, `NativeMenu`) enforce single-presenter ownership, synchronize interactive swipe-to-dismiss (iOS `.sheet`) and Android predictive-back/outside-tap dismissal back to Dart, and clean up safely if the Flutter widget/route is disposed while presented.

---

## 11. Accessibility, Internationalisation & User Preferences

Every design element must expose native platform accessibility semantics and pass assistive-technology checks:

- **VoiceOver (iOS) & TalkBack (Android):** Proper roles, labels, values, hints, actions, headings, selectable groups, and reading order without duplicate announcements between Flutter semantics and native semantics.
- **Liquid Glass Accessibility (iOS):** Respect **Reduce Transparency** (`accessibilityReduceTransparency`) and **Increase Contrast** so glass surfaces automatically fall back to legible, high-contrast frosted/opaque treatments without sacrificing legibility.
- **Motion Accessibility:** Respect iOS **Reduce Motion** (`accessibilityReduceMotion`) and Android **`ANIMATOR_DURATION_SCALE == 0`** across Material Expressive spring physics (`MotionScheme`), shape morphing, `LoadingIndicator`, Liquid Glass morph transitions, sheets, and banners.
- **Typography & Scaling:** Verify Dynamic Type and Android font scaling up to at least **200%** without clipped text or broken hit targets.
- **Localization & RTL:** Propagate Flutter `Localizations` locale and `Directionality` (`ltr`/`rtl`) dynamically to every native host. Never hardcode English strings or LTR layouts.

---

## 12. Compatibility, Versioning & Capability Discovery

Maintain [`doc/compatibility.md`](doc/compatibility.md) with the exact pinned matrix:
- Flutter & Dart SDK versions.
- Pigeon generator & runtime versions.
- Android AGP, Gradle, Kotlin, `minSdk`, `compileSdk`, Compose BOM, and `androidx.compose.material3` version (with Material 3 Expressive API inventory and any experimental opt-ins).
- Xcode, Swift version, iOS deployment target, and availability checks for iOS 26+ Liquid Glass (`#available(iOS 26.0, *)`).

Expose `NativeUiCapabilities.query()` returning:
- Backend (`compose`, `swiftui`, `fake`, `unsupported`), backend version, OS version, engine ID, protocol major/minor.
- Supported component IDs and explicit feature flags (e.g., `liquidGlass`, `material3`, `material3Expressive`, `expressiveMotionScheme`, `dynamicColor`, `symbolEffects`, `imeCompositionSync`).

---

## 13. Performance, Memory & Reliability Budgets

Because individual/grouped Flutter `Widget`s host native platform views, performance must be actively benchmarked on real Android and iOS hardware (never guessed):

Measure and document in [`doc/performance.md`](doc/performance.md):
- Single-widget & multi-widget first-frame time (e.g., screen with 1, 5, 15, and 25 native widgets).
- Intrinsic measurement round-trip latency and layout convergence (must converge in 1 measurement pass without frame jitter).
- Scrolling frame pacing when native controls appear inside Flutter `ListView` / `CustomScrollView` vs grouped `NativeSection` / `NativeCarousel`.
- GPU / thermal / frame-pacing cost of **Liquid Glass** (`GlassEffectContainer` vs multiple independent `.glassEffect` views) on iOS 26+ hardware.
- Compose recomposition counts and **Material Expressive** spring/shape-morphing frame pacing on mid-range Android hardware.
- Memory footprint and leak-free create/dispose churn across 50+ mount/unmount cycles.

Rules:
- Keep cohesive sibling controls inside composite widgets (`NativeButtonGroup`, `NativeFloatingToolbar`, `NativeGlassContainer`, `NativeTabBar`, `NativeSection`) rather than creating redundant per-item platform views.
- Diff view payloads in Dart before sending over Pigeon so unchanged widget rebuilds are no-ops.
- Dispose every platform view, hosting controller, Compose composition, image request, and callback deterministically.

---

## 14. Security & Robustness

Validate every payload crossing the native boundary:
- Enforce bounded string lengths, numeric ranges (`min < max`, non-negative spacing/radii), option/item counts, and image byte sizes (`<= 2 MiB`).
- Validate URL schemes (`http://` / `https://`) and forbid path traversal (`..`) on asset/file paths.
- Reject unknown/malformed enum indices or missing required fields with structured diagnostics, never native crashes.
- Never log text-field values, passwords, clipboard data, or private user content.
- Make disposal idempotent and ignore post-disposal callbacks safely.

---

## 15. Testing Strategy & `example/` Showcase

Every component must be verified across all applicable layers:

1. **Dart unit & widget tests (`test/`):**
   - Standard Flutter widget tree integration (`Column`, `Row`, `ListView`, `Scaffold`, `NativeTheme`).
   - Intrinsic & constrained sizing behavior via `FakeNativeRenderer` / test harness.
   - Controlled state, revision ordering, stale event rejection, IME echo protection, and disposal.
   - Full serialization & validation of shared, iOS Liquid Glass, and Android Material Expressive options.
2. **Android tests (`android/`):**
   - Kotlin unit tests for payload validation, view registry isolation, multi-engine safety, and state sync.
   - Compose UI & instrumented tests verifying Material 3 Expressive rendering, shape morphing, `MotionScheme`, semantics/TalkBack, RTL, font scale, and lifecycle/ViewTree owners.
3. **iOS tests (`ios/`):**
   - Swift unit tests for payload validation, view registry isolation, and state sync.
   - SwiftUI / XCTest UI tests verifying Liquid Glass (iOS 26+) & SwiftUI material fallback (iOS < 26), `UIHostingController` retention & `.clear` transparency, intrinsic `sizeThatFits`, VoiceOver, Reduce Transparency, Reduce Motion, Dynamic Type, and RTL.
4. **In-repo example & integration app (`example/`):**
   - Built as a **normal, idiomatic Flutter app** using standard Flutter routing/layouts and `native_ui_kit` widgets—**not** a full-screen custom AST shell.
   - Exercises every component family and provides live interactive property inspectors for **iOS Liquid Glass properties** (glass style, prominence, tint, interactivity, container morphing, tab bar behavior) and **Android Material 3 Expressive properties** (shape tokens, motion scheme, color roles, button sizes/groups/split buttons/toolbars/morphing loaders).
   - Must pass `flutter analyze`, `flutter test`, integration tests, and real Android + iOS builds on every major change.

---

## 16. Phased Development & Migration Roadmap

Work in small, verifiable vertical slices across **Dart + Android + iOS + Tests + Example**:

1. **Foundation — Widget Host, Intrinsic Sizing, Theme & Bridge:**
   - Standard Flutter `Widget` base infrastructure (`PlatformViewLink`, intrinsic-size `RenderBox` handshake, `NativeTheme` + `LiquidGlassThemeData` + `MaterialExpressiveThemeData`), per-view Pigeon bridge, capability discovery, Compose Material 3 Expressive dependency upgrade, and iOS 26+ Liquid Glass host transparency verification.
2. **Foundations & Actions (Expressive & Liquid Glass Core):**
   - `NativeText`, `NativeRichText`, `NativeIcon`, `NativeImage`, `NativeDivider`, `NativeGlassContainer`, `NativeButton`, `NativeIconButton`, `NativeToggleButton`, `NativeButtonGroup`, `NativeSplitButton`, `NativeFloatingActionButton`, `NativeFloatingActionButtonMenu`, `NativeFloatingToolbar`, `NativeMenu`.
3. **Inputs, Selection & Expressive Indicators:**
   - `NativeTextField`, `NativeSearchBar`, `NativeTextEditor`, `NativeSwitch`, `NativeCheckbox`, `NativeRadioGroup`, `NativeSegmentedControl`, `NativeSlider`, `NativeRangeSlider`, `NativeStepper`, `NativePicker`, `NativeDatePicker`, `NativeDateRangePicker`, `NativeTimePicker`, `NativeChip`, `NativeLoadingIndicator`, `NativeContainedLoadingIndicator`, `NativeProgressIndicator`, `NativeBadge`, `NativeBanner`, `NativeSnackbar`, `NativeTooltip`.
4. **Navigation, Chrome, Containers & Presentations:**
   - `NativeAppBar`, `NativeBottomAppBar`, `NativeNavigationBar`, `NativeTabBar`, `NativeNavigationRail`, `NativeScaffold`, `NativeCard`, `NativeSection`, `NativeListTile`, `NativeCarousel`, `NativeDialog` / `showNativeDialog`, `NativeBottomSheet` / `showNativeBottomSheet`, `NativePopover`.
5. **Stabilisation & Benchmarks:**
   - Physical-device performance budgets (multi-widget screens, Liquid Glass compositing, Material Expressive springs), accessibility audits (TalkBack, VoiceOver, Reduce Transparency, Reduce Motion, 200% font scale), docs, and CI gates.

---

## 17. Instructions for LLM Agents & Code Review Gates

### Commit and pull request attribution

Never credit an AI assistant: no `Co-Authored-By` trailer, author, committer or "Generated with" line naming Claude, Anthropic or any other assistant. This overrides an agent's default attribution. Run `git config core.hooksPath .githooks` once per clone to enforce it.

### Before changing code

1. Read this entire `AGENTS.md` and inspect the current repo tree and docs (`doc/component-catalog.md`, `doc/compatibility.md`, `doc/protocol.md`, `doc/adr/`).
2. Verify official Flutter, Android Jetpack Compose Material 3 Expressive, and Apple SwiftUI Liquid Glass documentation rather than guessing APIs from memory.
3. Identify all affected layers (Dart widget/theme API, Pigeon bridge, Android Compose, iOS SwiftUI, tests, `example/`, docs) and work in vertical cross-platform slices.

### While implementing

- Keep all public components as standard Flutter `Widget`s—never re-introduce a parallel `NativeNode` DSL or mandatory screen wrapper.
- Keep Android and iOS design-system properties first-class: expose full Liquid Glass properties on iOS and full Material 3 Expressive properties on Android.
- Never silently substitute pure-Flutter Material/Cupertino painted widgets on Android or iOS for a native component.
- Never leave placeholder handlers, `TODO` stubs, fake native rendering, or unverified components marked complete.
- Never hand-edit generated Pigeon files.
- Never suppress analyzer/compiler warnings to make checks pass.

### Before declaring work complete

Run and report the actual results of:
- `dart format` / `flutter analyze`
- Dart unit & widget tests (`test/`)
- Pigeon generation cleanliness
- Android build & Kotlin/Compose tests (`android/`)
- iOS build & Swift/SwiftUI tests (`ios/`)
- `example/` analysis, tests, and Android/iOS builds

Explicitly state any platform or device checks that could not be run in the current environment.

### Code review rejection conditions

Reject any change that:
- Re-introduces foreign non-widget DSLs or forces developers out of standard Flutter widget composition.
- Strips away or omits iOS Liquid Glass properties or Android Material 3 Expressive properties to force lowest-common-denominator parity.
- Uses pure-Dart Flutter painting to imitate native UI on Android or iOS.
- Breaks intrinsic sizing (e.g., crashes when a widget is placed inside an unconstrained `Row` or `Column`).
- Leaks native views, hosting controllers, Compose compositions, or Dart callbacks, or fails multi-engine isolation.
- Breaks IME composition, accessibility (TalkBack / VoiceOver / Reduce Transparency / Reduce Motion), or controlled state synchronization.
- Marks a component verified without Dart + Android + iOS implementation and tests.

---

## 18. Documentation & Official References

Keep repository docs synchronized with implementation (`README.md`, `doc/architecture.md`, `doc/component-catalog.md`, `doc/protocol.md`, `doc/compatibility.md`, `doc/performance.md`, `doc/accessibility.md`, `doc/troubleshooting.md`, `doc/adr/`).

### Official references (authoritative over recollection)

- **Flutter Platform Views & Plugins:**
  - Developing packages & plugins: <https://docs.flutter.dev/packages-and-plugins/developing-packages>
  - Android platform views: <https://docs.flutter.dev/platform-integration/android/platform-views>
  - iOS platform views: <https://docs.flutter.dev/platform-integration/ios/platform-views>
  - Pigeon: <https://pub.dev/packages/pigeon>
- **Android Jetpack Compose & Material 3 Expressive:**
  - Compose Material 3 & Expressive overview: <https://developer.android.com/develop/ui/compose/designsystems/material3>
  - Material 3 Expressive design guidance: <https://m3.material.io/>
  - Compose interoperability (`ComposeView`): <https://developer.android.com/develop/ui/compose/migrate/interoperability-apis/compose-in-views>
- **Apple SwiftUI & Liquid Glass:**
  - SwiftUI documentation: <https://developer.apple.com/documentation/swiftui>
  - Applying Liquid Glass to custom views (`glassEffect`, `Glass`, `GlassEffectContainer`): <https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views>
  - `UIHostingController`: <https://developer.apple.com/documentation/swiftui/uihostingcontroller>
  - Controls and indicators: <https://developer.apple.com/documentation/swiftui/controls-and-indicators>

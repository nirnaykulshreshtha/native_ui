# native_ui_kit

[![pub package](https://img.shields.io/pub/v/native_ui_kit.svg)](https://pub.dev/packages/native_ui_kit)

[pub.dev](https://pub.dev/packages/native_ui_kit) ·
[Releases](https://github.com/nirnaykulshreshtha/native_ui_kit/releases) ·
[Changelog](https://github.com/nirnaykulshreshtha/native_ui_kit/blob/main/CHANGELOG.md)

Native design-system widgets for Flutter. Each widget is an ordinary Flutter
`Widget`, and it is drawn by the platform's own toolkit:

- **iOS:** SwiftUI, with Apple Liquid Glass on iOS 26 and later
  (`glassEffect`, `Glass`, `.glass` and `.glassProminent` button styles,
  `buttonSizing`, `.confirm` and `.close` roles). iOS 15 to 25 get the matching
  SwiftUI materials and bordered styles.
- **Android:** Jetpack Compose with Material 3 Expressive
  (`material3:1.5.0`, `MaterialExpressiveTheme`, `MotionScheme`, shape morphing,
  a five-step size scale from `extraSmall` to `extraLarge`, and dynamic color).

There is no separate widget tree, no node wrapper, and no root view to wrap
your app in. Put native buttons, fields, pickers, bars, lists and sheets inside
any Flutter layout, next to ordinary widgets.

## Requirements

| | Version |
| :--- | :--- |
| Flutter / Dart | Flutter 3.50.3+, Dart 3.14.3+ |
| iOS | Deployment target 15.0. Liquid Glass needs iOS 26; Xcode 27 SDK |
| Android | `minSdk` 24, Dynamic color on API 31+, Compose BOM 2026.09.00 |
| Pigeon (dev) | 29.x, used only to regenerate the bridge |

Platforms outside iOS and Android (web, desktop) get an explicit fallback or a
diagnostic, never a fake native view. See `doc/compatibility.md`.

## Screenshots

The same screens from the example app, on an iPhone 14 Pro (iOS) and an Android 14 emulator. Each component is drawn by its platform's own toolkit, so the two sides differ on purpose. Status bars are cropped. Individual images are in [`doc/screenshots/ios`](https://github.com/nirnaykulshreshtha/native_ui_kit/tree/main/doc/screenshots/ios) and [`doc/screenshots/android`](https://github.com/nirnaykulshreshtha/native_ui_kit/tree/main/doc/screenshots/android).

### Button

![Button on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-button.png)

### Switch

![Switch on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-switch.png)

### Slider

![Slider on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-slider.png)

### List

![List on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-list.png)

### App Bar

![App Bar on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-app_bar.png)

### Scaffold

![Scaffold on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-scaffold.png)

### Bottom Navigation

![Bottom Navigation on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-navigation_bar.png)

### Date Range Picker

![Date Range Picker on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-date_range.png)

### Chip

![Chip on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-chip.png)

### Text Field

![Text Field on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-text_field.png)

### Dialog

![Dialog on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-o_dialog.png)

### Bottom Sheet

![Bottom Sheet on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-o_sheet.png)

### Snackbar

![Snackbar on iOS and Android](https://raw.githubusercontent.com/nirnaykulshreshtha/native_ui_kit/main/doc/screenshots/compare-o_snack.png)


## Install

```yaml
dependencies:
  native_ui_kit: ^0.1.0
```

Then run `flutter pub get`.

## Quick start

```dart
import 'package:flutter/widgets.dart';
import 'package:native_ui_kit/native_ui_kit.dart';

NativeTheme(
  data: const NativeThemeData(
    ios: NativeIosThemeData(
      glass: LiquidGlassThemeData(
        variant: NativeLiquidGlassVariant.regular,
        interactive: true,
      ),
    ),
    android: NativeAndroidThemeData(
      motionScheme: NativeAndroidMotionScheme.expressive,
      useDynamicColor: true,
    ),
  ),
  child: Center(
    child: NativeButton(
      label: 'Continue',
      icon: NativeIconToken.arrowForward,
      iconPosition: NativeButtonIconPosition.trailing,
      variant: NativeButtonVariant.filled,
      ios: const NativeButtonIosOptions(
        style: NativeIosButtonStyle.glassProminent,
        controlSize: NativeIosControlSize.large,
        borderShape: NativeIosButtonBorderShape.capsule,
      ),
      android: const NativeButtonAndroidOptions(
        style: NativeAndroidButtonStyle.filled,
        size: NativeAndroidButtonSize.medium,
        shape: NativeAndroidButtonShape.pill,
        pressedShape: NativeAndroidButtonShape.square,
      ),
      onPressed: () {},
    ),
  ),
);
```

Put `NativeTheme` above your `MaterialApp` or `WidgetsApp` so every page
inherits it. Options for one platform go in `ios:` or `android:`. The other
platform ignores them.

## Screens and bars

`NativeScaffold` puts a Flutter body between native bars. On iOS a large title
collapses while the body scrolls.

```dart
NativeScaffold(
  appBar: const NativeAppBar(
    title: 'Trips',
    variant: NativeAppBarVariant.large,
  ),
  body: ListView(
    children: [for (final trip in trips) Text(trip.name)],
  ),
  bottomBar: NativeNavigationBar(
    selectedIndex: tab,
    onDestinationSelected: (i) => setState(() => tab = i),
    destinations: const [
      NativeNavigationDestination(icon: NativeIconToken.home, label: 'Home'),
      NativeNavigationDestination(icon: NativeIconToken.person, label: 'Profile'),
    ],
  ),
);
```

Use `Navigator` as usual. `NativePageRoute` gives the platform's page transition
and back gesture, and an app bar adds its back button by itself.

## Overlays

```dart
final delete = await showNativeDialog<bool>(
  context: context,
  title: 'Delete this trip?',
  message: 'This cannot be undone.',
  actions: const [
    NativeDialogAction<bool>(label: 'Cancel', isCancel: true),
    NativeDialogAction<bool>(label: 'Delete', value: true, destructive: true),
  ],
);
```

There are also `showNativeActionSheet`, `showNativeBottomSheet`,
`showNativePopover`, `showNativeSnackbar`, and the context menu and tooltip
widgets.

## Checking what the device supports

```dart
final caps = await NativeUiCapabilities.query();
if (caps.supportsLiquidGlass) { /* Liquid Glass styles are available */ }
```

Each widget reports problems through `onDiagnostics`. A widget falls back to
Flutter content when the native view cannot be created, and the policy is set
with `NativeRenderPolicy`.

## Testing your app

Widget tests have no native views. Wrap the tree in a `FakeNativeBridge`:

```dart
import 'package:native_ui_kit/testing.dart';

await tester.pumpWidget(
  NativeBridgeScope(
    bridge: FakeNativeBridge(),
    child: const MyScreen(),
  ),
);
```

## Example app

`example/` is a catalogue of every component and foundation. It has a live
options panel for each one, a Code button that shows the source, and a Settings
page for the theme, text size and layout direction.

```bash
cd example
flutter run
```

To run it on an iPhone, open `example/ios/Runner.xcworkspace` in Xcode and
choose your development team under Signing & Capabilities. The project has no
team set, so the first build needs one.

## Repository layout

- `lib/`: the public API (`lib/native_ui_kit.dart`), the widgets, and the test
  helpers (`lib/testing.dart`).
- `pigeons/`: the typed bridge, the single source of the Dart, Kotlin and Swift
  message types. Regenerate with `tool/generate_pigeon.sh`. Never edit the
  generated files by hand.
- `ios/`: the Swift plugin, SwiftUI views and Swift tests.
- `android/`: the Kotlin plugin, Compose views and Kotlin tests.
- `example/`: the catalogue app.
- `doc/`: architecture, component catalog, protocol, compatibility,
  accessibility, performance, troubleshooting, and the decision records in
  `doc/adr/`.

## Documentation

- [`AGENTS.md`](AGENTS.md): the design and engineering contract.
- [`doc/architecture.md`](doc/architecture.md): how the native host works and
  how to add a component.
- [`doc/component-catalog.md`](doc/component-catalog.md): components and the
  options for each platform.
- [`doc/compatibility.md`](doc/compatibility.md): versions, OS gates, and what
  has been verified on which device.
- [`doc/releasing.md`](doc/releasing.md): publishing a new version.
- [`doc/accessibility.md`](doc/accessibility.md),
  [`doc/performance.md`](doc/performance.md),
  [`doc/troubleshooting.md`](doc/troubleshooting.md).

## Verification

Run the full check, which formats, analyzes and tests the Dart code, runs the
Kotlin tests, and builds the iOS plugin with its Swift tests:

```bash
./tool/verify_all.sh
```

Some checks need a device. See `doc/compatibility.md` for what has run on a
real iPhone and an Android emulator, and what has not.

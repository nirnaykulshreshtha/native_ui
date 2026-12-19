# native_ui

Native Flutter UI design system library using standard Flutter `Widget`s backed by genuine platform rendering:

- **iOS:** SwiftUI + **Apple Liquid Glass** (`iOS 26+` `.glassEffect`, `Glass`, `.glass` / `.glass(_:)` / `.glassProminent` button styles, `.buttonSizing`, `.confirm`/`.close` roles, with authentic SwiftUI fallbacks on iOS 15–25).
- **Android:** Jetpack Compose + **Material 3 Expressive** (`androidx.compose.material3:material3:1.5.0`, `MaterialExpressiveTheme`, `MotionScheme.expressive()`/`standard()`, `ButtonShapes` rest/pressed morphing, 5-tier size scale `extraSmall`–`extraLarge`, custom `ButtonColors` / `ButtonElevation` / `BorderStroke`, and dynamic color).

No foreign DSL, no `NativeNode` wrapper, and no mandatory root surface wrapper — drop native buttons, fields, pickers, bars, lists, and sheets inside standard Flutter `Row`, `Column`, `Wrap`, `Center`, `ListView`, or `Scaffold` trees alongside regular Flutter widgets.

## Quick Example

```dart
import 'package:flutter/widgets.dart';
import 'package:native_ui/native_ui.dart';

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
      variant: NativeButtonVariant.glassProminent,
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

## Documentation

- [`AGENTS.md`](AGENTS.md) — Authoritative architectural & design contract.
- [`docs/architecture.md`](docs/architecture.md) — How the shared native host works and how to add a component.
- [`docs/component-catalog.md`](docs/component-catalog.md) — Supported components and platform-specific option matrices.
- [`docs/protocol.md`](docs/protocol.md), [`docs/accessibility.md`](docs/accessibility.md), [`docs/performance.md`](docs/performance.md), [`docs/troubleshooting.md`](docs/troubleshooting.md)
- [`docs/compatibility.md`](docs/compatibility.md) — OS version gates, capability flags, non-mobile policy, and verification status.

## Verification

Run the repository verification script:

```bash
./tool/verify_all.sh
```

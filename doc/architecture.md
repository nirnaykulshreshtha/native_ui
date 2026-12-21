# Architecture

Public widgets are ordinary Flutter `Widget`s. Each one hands its properties to a shared host, which keeps one native view in sync.

| Layer | Shared by every component | Specific to `NativeButton` |
| :--- | :--- | :--- |
| Dart | `platform/native_view_host.dart`, `bridge/` | `platform/native_button_host.dart`, `widgets/actions/` |
| Bridge | `WireViewConfig`, `WireViewEvent` | `WireButtonProps`, `WirePressedEvent` |
| iOS | `Host/`, `State/`, `Renderer/ProtocolSpec.swift` | `Components/NativeButtonView.swift`, `Renderer/ButtonPayloadValidator.swift` |
| Android | `host/`, `state/`, `renderer/ProtocolSpec.kt` | `components/NativeButtonComposable.kt`, `renderer/ButtonPayloadValidator.kt` |

## Adding a component

1. In `pigeons/native_ui_kit_api.dart`, add a `WireComponentProps` subclass and any new `WireEventPayload` subclass, then run `./tool/generate_pigeon.sh`.
2. Add its ID to `NativeComponentIds` in Dart and to `ProtocolSpec` on iOS and Android.
3. Dart: add the public widget, its mapping in `WireMapper`, and an adapter that builds a `NativeViewHost`. List every value used by `buildProps` in `propsSignature`; a missing one means changes to it never reach native.
4. iOS: add the SwiftUI view, its validation, and a case in `NativeRootView.componentView` and `ProtocolSpec.validateViewConfig`.
5. Android: add the composable, its validation, and a case in `NativeRoot` and `ProtocolSpec.validateViewConfig`.
6. Teach `FakeNativeBridge` its estimated size, then add tests on all three sides and a page in `example/`.

See [ADR 0001](adr/0001-shared-native-view-host.md) for the reasoning.

## Android host

Compose looks for its lifecycle, saved state, and back dispatcher on the view tree. `FlutterActivity` provides none of them there, so `ComposeContainer` installs them. Without this, the app crashes on the first native view.

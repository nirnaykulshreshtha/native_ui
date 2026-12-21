# Troubleshooting

| Problem | Cause and fix |
|---|---|
| A control jumps back after a tap | The app did not store the new value. Update it in `onChanged` and rebuild. |
| The Android back button leaves the app from a nested page | Wrap the nested `Navigator` in `NavigatorPopHandler`. |
| Flutter text has different colors from native text | Use `NativeColors.of(context)` under a `NativeColorScope`. |
| Menus are not mirrored on Android | The app's manifest sets `android:supportsRtl="false"`. |
| Content sits under the status bar twice | Remove `SafeArea` around native bars. They handle it. |
| "Unsupported" in a widget test | Wrap the tree in `NativeBridgeScope` with a `FakeNativeBridge` from `package:native_ui_kit/testing.dart`. |
| Anything else | Pass `onDiagnostics` to the widget to see why native rejected it. |

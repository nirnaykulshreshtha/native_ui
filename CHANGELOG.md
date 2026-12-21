# Changelog

## Unreleased

- **Breaking:** properties that only one platform has moved into `ios:` and `android:` options, including every glass style and the wheel pickers. `NativeGlassContainer` draws no surface on Android. See `docs/adr/0004-platform-only-options.md`.
- Fixed lists on iOS jumping and flickering while they scroll under the status bar or home indicator.
- Android lists use Material 3 segmented list items, without disclosure chevrons; checkmark rows show radio buttons.
- Android shows the dropdown menu for the wheel picker style, orders dialog buttons the Material way, and uses Material sheet handle and motion.
- Large app bars on Android now collapse with the finger.
- Lists inside bottom sheets drag the sheet down from their top, and tapping the iOS status bar scrolls to the top.
- Fixed native views falling back to placeholders when the window had no size at launch.
- Fixed the Android back gesture popping pages in hidden tabs or under a sheet.
- Added icon, toggle, split, and floating action buttons, button groups, menus, and links.
- Added text fields, search bar, and text editor.
- Added switch, checkbox, radio group, segmented control, pickers, sliders, stepper, date and time pickers, and chips.
- Added loading and progress indicators, badges, banners, snackbars, and tooltips.
- Added rich text, images, carousel, and symbol effects.
- Added dialogs, action sheets, bottom sheets, popovers, and context menus.
- Added `NativePageRoute` with the platform's transition and back gesture. App bars add a back button by themselves.
- Added `NativeColors`, `NativeTypography`, `NativeShapes`, and `NativeMotion`.
- Large app bars collapse and floating toolbars move away while the body scrolls.
- Fixed a crash on Android when the first native view appeared.
- Snackbars stay above the bottom bar of a `NativeScaffold`.
- Native text on iOS now matches Flutter's text scale, and lists, banners, button groups, text fields, and alerts fit very large text.
- The Android manifest now declares right-to-left support.

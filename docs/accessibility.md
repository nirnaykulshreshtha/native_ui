# Accessibility

VoiceOver and TalkBack have not been tested with a person or a device yet.

- **Labels.** Pass `semanticLabel` for controls that show only an icon. An icon without a label is treated as decoration.
- **Translate these.** `NativeAppBar.backLabel` and the `barrierLabel` of sheets and popovers default to English.
- **Text size.** Native text follows Dynamic Type and the Android font size. Android was checked at 200% on three pages, iOS on about 20 screens. A text scale set in Flutter maps to the closest iOS text size. iOS keeps segmented controls, tab bars, and bar titles small.
- **Direction.** Native views follow Flutter's `Directionality`. Right-to-left was checked on Android, and on three pages on iOS.
- **Reduce Motion.** Animations stop when the device asks for it. Use `NativeMotion.resolve` in your own widgets.
- **Reduce Transparency.** Glass becomes opaque on iOS.

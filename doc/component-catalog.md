# Component Catalog

This catalog tracks implemented `native_ui_kit` Flutter widgets, their native backing components, and their complete platform option contracts.

---

## `NativeButton` (`lib/src/widgets/actions/native_button.dart`)

- **Component ID:** `native.button` (`NativeComponentIds.button`)
- **Flutter Layout Contract:** Supports both tight/bounded constraints (`SizedBox`, `Expanded`) and intrinsic/unbounded measurement (`Row`, `Column`, `Wrap`, `Center`) via native measurement (`UIHostingController.sizeThatFits(in:)` on iOS, Compose sub-measured `Layout` on Android) with a `>= 0.5px` relayout hysteresis threshold. Dry layout is supported.
- **Tight widths:** When the parent dictates an exact width (`Expanded`, `SizedBox(width:)`, a `ListView` child), the visible native button stretches to fill it, like Flutter's own buttons. Set `sizing: fitted` (iOS) or `widthSizing: wrapContent` (Android) to keep the natural width, centered.
- **Minimum touch target:** At least 44pt on iOS and 48dp on Android unless the parent forces a smaller size. The visible button keeps its native size; on iOS the transparent margin is tappable, and on Android Material's `minimumInteractiveComponentSize` applies.
- **Cross-Platform Properties:**
  - `label` (`String?`), `icon` (`NativeIconToken?`), `iconPosition` (`leading` | `trailing`)
  - `onPressed` (`VoidCallback?`), `enabled` (`bool`), `loading` (`bool`)
  - `variant` (`automatic` | `filled` | `tonal` | `elevated` | `outlined` | `text`). Liquid Glass is an iOS option, not a shared variant.
  - `tintColor` (`Color?`)
  - `semanticLabel`, `semanticHint`, `testId`
  - `policy` (`NativeRenderPolicy`), `fallbackBuilder`, `onDiagnostics`, `gestureRecognizers`, `bridge`

### iOS (`NativeButtonIosOptions` — SwiftUI + Apple Liquid Glass)

Backed by `UIHostingController<NativeRootView>` inside a non-opaque `UiKitView` (`.clear` background for authentic glass refraction).

| Option | SwiftUI / Liquid Glass Mapping | Minimum OS |
| :--- | :--- | :--- |
| `style` (`automatic`, `plain`, `borderless`, `bordered`, `borderedProminent`, `glass`, `glassProminent`, `customGlass`) | `.buttonStyle(...)`; `customGlass` uses `.buttonStyle(.plain)` + `.glassEffect(_:in:)` | iOS 15+ (`glass` / `glassProminent` / `customGlass` native on iOS 26.0+; SwiftUI fallbacks on iOS 15–25) |
| `glass` (`NativeLiquidGlassOptions`: `variant` `.regular`/`.clear`/`.identity`, `tint`, `interactive`) | `SwiftUICore.Glass` on `customGlass` (`26.0+`) & `GlassButtonStyle(glass)` (`26.1+`) | iOS 26.0+ (`customGlass`), iOS 26.1+ (`.glass(glass)`) |
| `role` (`standard`, `destructive`, `cancel`, `confirm`, `close`) | `Button(role:action:)` | iOS 15+ (`confirm`, `close` iOS 26.0+) |
| `borderShape` + `cornerRadius` | `.buttonBorderShape(...)` (`automatic`, `capsule`, `circle`, `roundedRectangle(radius:)`) | iOS 15+ (`circle` iOS 17.0+) |
| `controlSize` (`mini`, `small`, `regular`, `large`, `extraLarge`) | `.controlSize(...)` | iOS 15+ (`extraLarge` iOS 17.0+) |
| `sizing` (`automatic`, `fitted`, `flexible`) | `.buttonSizing(...)` + Flutter `fillWidth` layout flag | iOS 26.0+ (flexible width also respected in Flutter layout on iOS 15+) |
| `repeatBehavior` (`automatic`, `enabled`, `disabled`) | `.buttonRepeatBehavior(...)` | iOS 17.0+ |
| `tint`, `foregroundColor`, `fontSize`, `fontWeight`, `maxLines`, `symbolRenderingMode`, `iconSize`, `contentPadding`, `disableAnimations` | SwiftUI view & label modifiers | iOS 15+ |

### Android (`NativeButtonAndroidOptions` — Jetpack Compose Material 3 Expressive)

Backed by `ComposeView` wrapped in `MaterialExpressiveTheme` (`androidx.compose.material3:material3:1.5.0`) and `AndroidViewSurface` (`surfaceHybrid` default or `expensiveHybrid`).

| Option | Compose / Material 3 Expressive Mapping | Notes |
| :--- | :--- | :--- |
| `style` (`filled`, `tonal`, `elevated`, `outlined`, `text`) | `Button`, `FilledTonalButton`, `ElevatedButton`, `OutlinedButton`, `TextButton` | Uses `ButtonShapes` overloads when shape/morphing is configured |
| `size` (`extraSmall`, `small`, `medium`, `large`, `extraLarge`) | `ButtonDefaults.ExtraSmallContainerHeight`..`ExtraLargeContainerHeight`, `contentPaddingFor`, `iconSizeFor`, `iconSpacingFor`, `textStyleFor` | Full 5-tier Expressive size scale |
| `shape`, `cornerRadius`, `pressedShape`, `pressedCornerRadius` | `ButtonDefaults.shapesFor(...)` & `ButtonShapes(shape, pressedShape)` | Supports `automatic`, `pill`, `square`, `rounded`, `cut`, and `none` (`pressedShape`) |
| `motionScheme` (`expressive`, `standard`) | `MotionScheme.expressive()` / `MotionScheme.standard()` on `MaterialExpressiveTheme` | Respects OS Reduce Motion / `ANIMATOR_DURATION_SCALE == 0` |
| `colors` (`NativeAndroidButtonColors`) | `ButtonColors` (enabled & disabled container/content roles) | Maps to each variant's `ButtonDefaults.*Colors(...)` |
| `elevation` (`NativeAndroidButtonElevation`) | `ButtonElevation` (default, pressed, focused, hovered, disabled in dp) | Ignored by borderless `TextButton` per M3 spec |
| `border` (`NativeAndroidBorderStroke`) | `BorderStroke(width.dp, color)` | — |
| `contentPadding`, `widthSizing` (`wrapContent`, `fillMaxWidth`), `iconSize`, `iconSpacing`, `fontSize`, `fontWeight`, `maxLines`, `softWrap`, `useDynamicColor`, `compositionMode` | Compose `PaddingValues`, `Modifier.fillMaxWidth()`, `Text` styling, `dynamic*ColorScheme` (API 31+) | Dynamic color falls back cleanly when pre-API-31 or disabled |

---

## Other components

All share one native host ([architecture](architecture.md)) and inherit `NativeTheme`, text direction, and font scale. `example/` has a page for each one.

In the last column, "app" means the app owns the value and passes it back in ([ADR 0002](adr/0002-controlled-values-and-hybrid-surfaces.md)).

### Actions

| Widget | iOS | Android | Value |
|---|---|---|---|
| `NativeIconButton`, `.toggle` | Button with an SF Symbol, glass on 26+ | `IconButton` family, shape-morphing `IconToggleButton` | app |
| `NativeToggleButton` | `Toggle` with `.button` style | `ToggleButton` | app |
| `NativeButtonGroup`, `.selectable` | Glass buttons in `GlassEffectContainer`; stacked when they do not fit (iOS 16+) | `ButtonGroup`, connected toggle buttons | app |
| `NativeSplitButton` | `Button` and `Menu` | `SplitButtonLayout` | none |
| `NativeFloatingActionButton`, `.menu` | Prominent glass button, `Menu` | FAB sizes, extended FAB, `FloatingActionButtonMenu` | none |
| `NativeMenu` | `Menu` | `DropdownMenu` | none |
| `NativeContextMenu` | `UIMenu` at the press | `DropdownMenu` at the press | none |
| `NativeLink` | Linked `AttributedString` | Linked `AnnotatedString` | none |

### Text input

| Widget | iOS | Android | Value |
|---|---|---|---|
| `NativeTextField` | `TextField`, `SecureField` | `OutlinedTextField`, `TextField` | app |
| `NativeSearchBar` | Capsule field | Material search field | app |
| `NativeTextEditor` | `TextField(axis: .vertical)`, `TextEditor` before iOS 16 | Multiline `OutlinedTextField` | app |

### Selection

| Widget | iOS | Android | Value |
|---|---|---|---|
| `NativeSwitch` | `Toggle` | `Switch` | app |
| `NativeCheckbox` | Checkbox symbols | `Checkbox`, `TriStateCheckbox` | app |
| `NativeRadioGroup` | Rows with radio symbols | `RadioButton` | app |
| `NativeSegmentedControl` | Segmented `Picker` | Connected button group | app |
| `NativePicker` | `Menu` or wheel `Picker` | `ExposedDropdownMenuBox` | app |
| `NativeSlider` | `Slider` | `Slider` | app |
| `NativeRangeSlider` | Custom SwiftUI track; iOS has no control for this | `RangeSlider` | app |
| `NativeStepper` | `Stepper` | Two tonal icon buttons; Material has no stepper | app |
| `NativeDatePicker`, `NativeTimePicker` | `DatePicker` | `DatePickerDialog`, `DatePicker`, `TimePicker`, `TimeInput` | app |
| `NativeDateRangePicker` | Two `DatePicker`s, one above the other | `DateRangePicker` | app |
| `NativeChip` | Capsule button; iOS has no chip | Assist, filter, input, suggestion chips | app |

### Feedback

| Widget | iOS | Android |
|---|---|---|
| `NativeLoadingIndicator`, `NativeContainedLoadingIndicator` | Circular `ProgressView` | `LoadingIndicator`, `ContainedLoadingIndicator` |
| `NativeProgressIndicator.linear`, `.circular` | `ProgressView` | Flat or wavy indicators |
| `NativeBadge` | Red capsule | `Badge` |
| `NativeBanner` | Tinted panel | Tonal `Surface` |
| `showNativeSnackbar` | Floating glass surface, above the scaffold's bottom bar | `Snackbar` |
| `NativeTooltip` | Small floating panel | `PlainTooltip` look |

### Text, media, and containers

| Widget | iOS | Android |
|---|---|---|
| `NativeText`, `NativeRichText` | `Text`, Dynamic Type | `Text`, Material type scale |
| `NativeIcon` | SF Symbol, rendering modes, symbol effects (17+) | Material icon |
| `NativeImage` | `Image` | `Image` |
| `NativeCarousel` | `ScrollView`, view-aligned (17+) | Hero, multi-browse, uncontained carousels |
| `NativeDivider` | Separator color | `HorizontalDivider`, `VerticalDivider` |
| `NativeCard` | Continuous rounded rectangle | `Surface` in card colors |
| `NativeGlassContainer` | `.glassEffect` (26+), material before | No surface: Android has no glass |
| `NativeSection`, `NativeListTile` | `UITableView` | `ListItem`, `Switch` |

### Navigation

| Widget | iOS | Android |
|---|---|---|
| `NativeScaffold` | Flutter layout around native bars | same |
| `NativePageRoute` | Horizontal push, edge swipe back | Fade-forward, predictive back (14+) |
| `NativeAppBar` | `UINavigationBar` | `TopAppBar`, centered, medium, large |
| `NativeNavigationBar` | `UITabBar` | `NavigationBar` |
| `NativeTabBar` | Segmented `Picker` | `PrimaryTabRow`, scrollable |
| `NativeNavigationRail` | Vertical glass buttons | `NavigationRail` |
| `NativeFloatingToolbar` | Glass buttons in `GlassEffectContainer` | Horizontal and vertical floating toolbars |
| `NativeBottomAppBar` | `UIToolbar` | `BottomAppBar` |

### Overlays

| Function | iOS | Android |
|---|---|---|
| `showNativeDialog` | `UIAlertController` | `AlertDialog` |
| `showNativeActionSheet` | `UIAlertController`, action sheet style | `ModalBottomSheet` |
| `showNativeBottomSheet` | Native surface behind Flutter content | same |
| `showNativePopover` | Glass panel behind Flutter content | Tonal surface behind Flutter content |

### Design tokens for Flutter content

| Token | Source |
|---|---|
| `NativeColors.of(context)` | The device's colors, including wallpaper colors on Android 12+. Put a `NativeColorScope` near the root. |
| `NativeTypography.of(context, role)` | The platform type scale |
| `NativeShapes`, `NativeMotion` | Corner radii, durations, and curves. `NativeMotion.resolve` returns zero when animations are off. |

### Behavior

- **Back.** `NativeAppBar` adds a back button when the page can be popped, and a close button on full-screen pages. Pass a translated `backLabel`; the default is English. `PopScope` can block every way back.
- **Nested navigators.** Wrap them in Flutter's `NavigatorPopHandler`, as `example/lib/main.dart` does, or the Android back button leaves the app.
- **Scrolling.** Inside `NativeScaffold`, medium and large app bars collapse and a floating toolbar moves away when the body scrolls.
- **Platform options.** A property that only one platform has is set through `ios:` or `android:`, and never reaches the other platform.

  | Widget | `ios:` | `android:` |
  |---|---|---|
  | `NativeIconButton` | glass style, control size | size |
  | `NativeButtonGroup` | glass, control size | size |
  | `NativeMenu`, `NativeSplitButton` | glass style | |
  | `NativeFloatingToolbar` | glass | vibrant colors |
  | `NativeSwitch` | | thumb icon |
  | `NativeChip` | | elevated |
  | `NativeProgressIndicator` | | wavy |
  | `NativeNavigationBar` | | labels |
  | `NativeTabBar` | | scrollable |
  | `showNativeDialog` | | icon |
  | `showNativePopover` | glass | |
  | `NativeIcon` | rendering mode, weight, animation | |
  | `NativePicker` | wheel | |
  | `NativeDatePicker` and time, range | wheels | text input |

- **Flutter children.** Cards, glass containers, sheets, and popovers draw a native surface behind a Flutter `child`. The surface ignores touches, so there is no native ripple.
- **Sizing.** Bars, sections, and fields fill the width and report their height. Other controls use their natural size. A rail needs a bounded height.
- **Safe areas.** Bars cover the status bar and home indicator themselves. In landscape, put `SafeArea(top: false, bottom: false)` around the pages.
- **Grouping.** A bar, group, section, or carousel is one platform view whatever its item count.
- **Dates** cross the bridge as wall-clock time, so a time zone change never moves them.

### Known limits

- Only `NativeButton` has full `ios` and `android` option objects. Other components expose the main properties of each platform.
- Dragging a sheet does not hand over from a scrollable inside it.
- The iOS tab bar does not minimize on scroll and has no accessory. iOS tabs ignore icons.
- Lists have no swipe actions. Text has no custom fonts.
- On Android, a text size set only inside the app does not reach menus and dialogs; the system text size does.
- Labels in the bottom bar and rail stop growing at 130% on Android so that they fit.

# ADR 0003: Text input, overlays, page routes, and design tokens

- **Status:** Accepted
- **Date:** 2026-12-19

## Context

ADR 0002 covered single values. Text fields also have a cursor and unfinished composition. Dialogs, sheets, and pages need an owner, and Flutter content next to native controls needs matching colors.

## Decision

1. **Text uses the acknowledgement rule of ADR 0002.** The native field keeps its own text, cursor, and composition until Dart has seen the latest edit. Then the app's value wins. Focus works the same way and follows a Flutter `FocusNode`.
2. **Flutter's `Navigator` owns every overlay.** Dialogs, sheets, and popovers are routes, so back, `PopScope`, and disposal work as usual. Alerts and menus are fully native. Sheets and popovers are a native surface behind Flutter content.
3. **Page transitions are Flutter's.** Native views move with the page. `NativePageRoute` uses the platform's transition and back gesture.
4. **Colors come from the device.** `getColors` returns the resolved native colors. Until it answers, `NativeColors` uses platform defaults.

## Consequences

- A sheet is not a system sheet on iOS, so it does not scale the page behind it.
- The first frame may show default colors.

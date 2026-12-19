# ADR 0002: Controlled values and surfaces behind Flutter content

- **Status:** Accepted
- **Date:** 2026-12-19

## Context

Navigation bars and list switches show a value the app owns, but native controls change it the moment the user taps. Cards and glass containers need a native surface around arbitrary Flutter widgets. ADR 0001 left the first question open.

## Decision

1. **Native shows the choice at once and reports it.** It changes its own copy of the config, then sends the event.
2. **Every config carries `ackedEventSequence`,** the last event Dart had handled. While native is ahead of it, native keeps its own value, so an update built earlier cannot undo a tap.
3. **Dart always answers.** After each event, a component with a controlled value sends its current value again on the next frame. If the app declined the change, native goes back.
4. **Surfaces sit behind Flutter content.** `NativeCard` and `NativeGlassContainer` place a native view under a Flutter `child` and exclude it from hit testing. Flutter keeps laying out and drawing the child.
5. **Bars receive their insets from Flutter.** Automatic safe areas are off in the iOS host (16.4+), so insets are never applied twice.

## Consequences

- Text input will need more than this rule, because the cursor and unfinished composition must also survive.
- The added config fields stay within protocol 2.0, which has not been released.

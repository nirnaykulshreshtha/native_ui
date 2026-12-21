# ADR 0004: Platform-only properties live in platform options

- **Status:** Accepted
- **Date:** 2026-12-21

## Context

Shared enums and parameters carried values that only one platform could draw: glass variants, the wheel picker, wavy progress, and so on. Android then imitated iOS features it does not have, or silently ignored the value.

## Decision

1. A shared property exists only when both platforms draw it.
2. Everything else is set through `ios:` or `android:` option objects, and Dart sends it only to that platform.
3. Glass is iOS only. `NativeGlassContainer` draws no surface on Android, and `showNativePopover` uses a Material card there.
4. The wire protocol is unchanged.

## Consequences

This breaks source compatibility. `NativeButtonVariant.glass`, `glassProminent`, the glass icon button styles, `NativePickerStyle.wheel`, `NativeDatePickerStyle.wheel`, and several top-level parameters moved into platform options.

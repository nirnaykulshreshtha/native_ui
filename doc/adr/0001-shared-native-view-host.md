# ADR 0001: One shared native view host for every component

- **Status:** Accepted
- **Date:** 2026-12-19

## Context

`NativeButton` was the only component, and its hosting code (capability lookup, revisions, measurement, events, fallback, disposal) was written specifically for it on Dart, iOS, and Android. The bridge had button-only calls (`createOrUpdateButton`, `onButtonPressed`). Each new component would have had to copy all of it.

## Decision

1. **One bridge shape.** `WireViewConfig` carries what every component shares (identity, revision, action ID, enabled state, accessibility metadata, constraints, theme) plus a sealed `WireComponentProps`. Native sends user events as `WireViewEvent` with a sealed `WireEventPayload`. The protocol is now **2.0**, because this is incompatible with 1.0.
2. **One platform view type.** `dev.nativeui.native_ui_kit/view` serves every component. The native root picks the renderer from the props type.
3. **One host per layer.** `NativeViewHost` (Dart), `SwiftUiPlatformView` / `NativeRootView` (iOS), and `ComposeHostView` / `NativeRoot` (Android) own lifecycle, sizing, and theme. A component supplies only its props, size estimate, fallback, event handling, validation, and native view.
4. **Stable action IDs.** The action ID changes only when a control becomes interactive or stops being interactive, not on every update. Previously a tap in flight during a Dart rebuild was dropped as stale.

## Consequences

- Dart and Kotlin fail to compile when a new props type is not handled, because the types are sealed. Swift protocols are not sealed, so iOS rejects an unhandled type at runtime with `unsupportedCapability`.
- Generation and event-sequence checks still reject events from replaced or disposed views.
- Controlled values (switch, slider, text) still need an echo rule so an old Dart value cannot overwrite newer native input. [ADR 0002](0002-controlled-values-and-hybrid-surfaces.md) defines it.

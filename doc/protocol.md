# Protocol

`pigeons/native_ui_kit_api.dart` is the only source. Run `./tool/generate_pigeon.sh` after changing it, and never edit the generated files. The version is 2.0 and has not been released.

| Call | Direction | Purpose |
|---|---|---|
| `getCapabilities` | Dart to native | Backend, versions, components, features |
| `getColors` | Dart to native | Device colors for a theme |
| `createOrUpdateView` | Dart to native | Send a view's full state |
| `updateViewConstraints` | Dart to native | Maximum size for measuring |
| `disposeView` | Dart to native | Release a view |
| Events, measured size, diagnostics | native to Dart | User actions, natural size, problems |

## Rules

- A config carries the view ID, generation, revision, and `ackedEventSequence`. Older revisions are rejected.
- An event carries the view ID, generation, revision, and a sequence number. Dart ignores events from old generations and removed callbacks.
- Both platforms validate every payload and reject it with a diagnostic instead of crashing.
- `WireItemPressedEvent` uses index -1 for the part that is not an item: the app bar's leading button, the main part of a split button, removing a chip, closing a banner, or dismissing a dialog.
- Dates are wall-clock time written as UTC milliseconds.

## Limits

Images may come from assets, absolute file paths, `http` or `https` addresses, or up to 2 MiB of memory. Paths with `..` are rejected.

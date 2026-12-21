# Releasing

```bash
dart tool/release.dart --dry-run
dart tool/release.dart
```

Before you start, be on `main` with everything committed, and list the changes
under `## Unreleased` in `CHANGELOG.md`.

## Which version

| Command | Version released |
| :--- | :--- |
| `dart tool/release.dart` | The one in `pubspec.yaml` if pub.dev does not have it, otherwise the next patch |
| `dart tool/release.dart minor` | Next minor. Also `patch` and `major` |
| `dart tool/release.dart 1.0.0-dev.1` | Exactly that one |

The script writes the version to `pubspec.yaml`, the podspec, the Android build
file, the README and the changelog heading.

## What it does

1. Checks the branch, the working tree, `origin/main`, the tag and pub.dev.
2. Writes the version, then runs `tool/verify_all.sh`.
3. Commits `Release X.Y.Z` and runs `flutter pub publish --dry-run`, which must
   pass with no warnings.
4. Runs `flutter pub publish`. It asks you to confirm.
5. Once pub.dev lists the version, tags `vX.Y.Z` and pushes.

## When something goes wrong

- A failed check, a declined confirmation or Ctrl-C undoes the version changes.
- If the upload cannot be confirmed, the commit is kept and nothing is pushed.
  The script prints what to do.
- If the version was published but not pushed, run the script again with no
  arguments.

A published version cannot be deleted or reused. It can be retracted on pub.dev
within 7 days.

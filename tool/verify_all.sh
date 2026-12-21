#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ANDROID_HOME_DEFAULT="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
JAVA_HOME_DEFAULT="${JAVA_HOME:-/Applications/Android Studio.app/Contents/jbr/Contents/Home}"

echo "==> 1. Format & analyze native_ui_kit"
cd "$ROOT_DIR"
dart format --output=none --set-exit-if-changed lib test tool example/lib example/test
flutter analyze --fatal-infos

echo "==> 2. Run native_ui_kit Dart tests"
flutter test

echo "==> 3. Run example app analyze & widget tests"
(
  cd "$ROOT_DIR/example"
  flutter analyze --fatal-infos
  flutter test
)

echo "==> 4. Run native_ui_kit Android Kotlin unit tests"
(
  cd "$ROOT_DIR/example/android"
  ANDROID_HOME="$ANDROID_HOME_DEFAULT" JAVA_HOME="$JAVA_HOME_DEFAULT" \
    ./gradlew :native_ui_kit:testDebugUnitTest --console=plain
)

if [[ "$(uname -s)" == "Darwin" ]]; then
  echo "==> 5. Compile native_ui_kit iOS plugin & RunnerTests"
  (
    cd "$ROOT_DIR/example"
    flutter build ios --config-only --no-codesign
    xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner \
      -destination "generic/platform=iOS" \
      -configuration Debug build-for-testing CODE_SIGNING_ALLOWED=NO -quiet
  )
fi

echo "==> All checks passed!"

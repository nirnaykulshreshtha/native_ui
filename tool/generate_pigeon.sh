#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ ! -f "pigeons/native_ui_kit_api.dart" ]]; then
  echo "No pigeons/native_ui_kit_api.dart schema defined yet; skipping codegen."
  exit 0
fi

dart run pigeon --input pigeons/native_ui_kit_api.dart
dart format lib/src/bridge/messages.g.dart >/dev/null || true

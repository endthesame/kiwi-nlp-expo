#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
work="$root/.kiwi-build"
bash "$root/scripts/build-kiwi-ios.sh" --host
bash "$root/scripts/prepare-model.sh"
mkdir -p "$work/test-headers"
cp "$work/source/include/kiwi/capi.h" "$work/source/include/kiwi/Macro.h" "$work/test-headers/"
cat > "$work/test-headers/module.modulemap" <<'MAP'
module CKiwiExpo {
  header "capi.h"
  export *
}
MAP

xcrun swiftc -module-cache-path "$work/swift-cache" -I "$work/test-headers" \
  "$root/ios/KiwiEngine.swift" "$root/tests/KiwiEngineTests.swift" \
  "$work/host/libkiwi_static.a" -lc++ -lz -o "$work/kiwi-tests"
"$work/kiwi-tests" "$root/ios/Resources/KiwiExpoModel.bundle" "$root/tests/fixtures.json"

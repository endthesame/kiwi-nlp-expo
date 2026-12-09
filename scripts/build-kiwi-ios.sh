#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
work="$root/.kiwi-build"
source="$work/source"
metadata="$root/kiwi-upstream.json"
revision="$(node -p 'require(process.argv[1]).commit' "$metadata")"
tag="$(node -p 'require(process.argv[1]).tag' "$metadata")"
repository="$(node -p 'require(process.argv[1]).repository' "$metadata")"
mkdir -p "$work" "$root/ios/Vendor"
if [[ ! -d "$source/.git" ]]; then
  GIT_LFS_SKIP_SMUDGE=1 git clone --depth 1 --branch "$tag" "$repository" "$source"
fi
[[ "$(git -C "$source" rev-parse HEAD)" == "$revision" ]] || {
  echo "Expected Kiwi $revision in $source" >&2
  exit 1
}
if git -C "$source" submodule status --recursive | grep -qE '^[-+U]'; then
  GIT_LFS_SKIP_SMUDGE=1 git -C "$source" submodule update --init --recursive --depth 1
fi

build() {
  local name="$1" sdk="$2" arch="$3"
  shift 3
  cmake -S "$source" -B "$work/$name" \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_OSX_SYSROOT="$sdk" \
    -DCMAKE_OSX_ARCHITECTURES="$arch" -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY \
    -DKIWI_BUILD_DYNAMIC=OFF -DKIWI_BUILD_CLI=OFF -DKIWI_BUILD_EVALUATOR=OFF \
    -DKIWI_BUILD_MODEL_BUILDER=OFF -DKIWI_BUILD_TEST=OFF -DKIWI_USE_CPUINFO=OFF \
    "$@"
  cmake --build "$work/$name" --target kiwi_static --parallel "${KIWI_BUILD_JOBS:-4}"
}

if [[ "${1:-}" == "--host" ]]; then
  build host macosx "$(uname -m)"
  exit
fi
build device iphoneos arm64 -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_DEPLOYMENT_TARGET=16.4
build sim-arm64 iphonesimulator arm64 -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_DEPLOYMENT_TARGET=16.4
build sim-x86_64 iphonesimulator x86_64 -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_DEPLOYMENT_TARGET=16.4

mkdir -p "$work/headers" "$work/simulator"
cp "$source/include/kiwi/capi.h" "$source/include/kiwi/Macro.h" "$work/headers/"
cat > "$work/headers/module.modulemap" <<'MAP'
module CKiwiExpo {
  header "capi.h"
  export *
}
MAP
xcrun lipo -create "$work/sim-arm64/libkiwi_static.a" "$work/sim-x86_64/libkiwi_static.a" \
  -output "$work/simulator/libkiwi_static.a"
rm -rf "$work/KiwiCore.xcframework"
xcodebuild -create-xcframework \
  -library "$work/device/libkiwi_static.a" -headers "$work/headers" \
  -library "$work/simulator/libkiwi_static.a" -headers "$work/headers" \
  -output "$work/KiwiCore.xcframework"
rm -rf "$root/ios/Vendor/KiwiCore.xcframework"
mv "$work/KiwiCore.xcframework" "$root/ios/Vendor/"

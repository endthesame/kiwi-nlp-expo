#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
version="$(node -p 'require(process.argv[1]).version' "$root/package.json")"
variant="${1:-core}"
case "$variant" in
  core|offline) ;;
  *) echo "Usage: $0 [core|offline]" >&2; exit 1 ;;
esac
archive="$root/dist/kiwi-nlp-expo-$version-$variant.tgz"
consumer="$(mktemp -d "${TMPDIR:-/tmp}/kiwi-expo-consumer.XXXXXX")"
trap 'rm -rf "$consumer"' EXIT

(cd "$root/dist" && shasum -a 256 -c "${archive##*/}.sha256")
cp "$root/example/index.js" "$root/example/app.json" "$consumer/"
node - "$root/example/package.json" "$consumer/package.json" "$archive" <<'JS'
const fs = require('node:fs');
const [, , example, output, archive] = process.argv;
const { dependencies } = require(example);
dependencies['kiwi-nlp-expo'] = `file:${archive}`;
fs.writeFileSync(output, JSON.stringify({
  name: 'kiwi-expo-release-check',
  version: '0.0.0',
  private: true,
  main: 'index.js',
  dependencies,
}, null, 2));
JS

cd "$consumer"
npm install --no-audit --no-fund
CI=1 EXPO_OFFLINE=1 npx expo prebuild --platform ios --no-install
(cd ios && pod install)
CI=1 EXPO_OFFLINE=1 xcodebuild \
  -workspace ios/KiwiExample.xcworkspace -scheme KiwiExample -configuration Release \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$consumer/DerivedData" \
  ARCHS=arm64 CODE_SIGNING_ALLOWED=NO -quiet build
app="$consumer/DerivedData/Build/Products/Release-iphonesimulator/KiwiExample.app"
test -s "$app/main.jsbundle"
if [[ "$variant" == "offline" ]]; then
  test -s "$app/KiwiExpoModel.bundle/cong.mdl"
else
  test ! -e "$app/KiwiExpoModel.bundle"
fi

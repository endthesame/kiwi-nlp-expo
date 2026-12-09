#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
version="$(node -p 'require("./package.json").version')"
archive="kiwi-nlp-expo-$version.tgz"

if [[ -n "${RELEASE_TAG:-}" && "$RELEASE_TAG" != "v$version" ]]; then
  echo "Tag $RELEASE_TAG does not match package version $version." >&2
  exit 1
fi

mkdir -p dist
staging="$(mktemp -d "$root/dist/.pack.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
npm pack --json --pack-destination "$staging" > "$staging/manifest.json"
node - "$staging/manifest.json" <<'JS'
const fs = require('node:fs');
const [pack] = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const files = new Set(pack.files.map(file => file.path));
const required = [
  'LICENSE',
  'NOTICE',
  'kiwi-upstream.json',
  'build/index.js',
  'build/index.d.ts',
  'expo-module.config.json',
  'ios/KiwiExpo.podspec',
  'ios/Vendor/KiwiCore.xcframework/Info.plist',
  'ios/Vendor/KiwiCore.xcframework/ios-arm64/libkiwi_static.a',
  'ios/Vendor/KiwiCore.xcframework/ios-arm64_x86_64-simulator/libkiwi_static.a',
  'ios/Resources/KiwiExpoModel.bundle/cong.mdl',
  'ios/Resources/KiwiExpoModel.bundle/sj.morph',
];
const missing = required.filter(file => !files.has(file));
if (missing.length) {
  console.error('Missing release files:\n' + missing.join('\n'));
  console.error('Run npm run build, npm run build:ios and npm run prepare:model before packaging.');
  process.exitCode = 1;
}
JS
(cd "$staging" && shasum -a 256 "$archive" > "$archive.sha256")
mv "$staging/$archive" "$staging/$archive.sha256" dist/
printf 'Created dist/%s and its SHA-256 checksum.\n' "$archive"

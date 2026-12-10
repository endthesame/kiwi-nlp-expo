#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
version="$(node -p 'require("./package.json").version')"
archive="kiwi-nlp-expo-$version.tgz"
model="$(node -p 'require("./kiwi-upstream.json").modelArchive')"

if [[ -n "${RELEASE_TAG:-}" && "$RELEASE_TAG" != "v$version" ]]; then
  echo "Tag $RELEASE_TAG does not match package version $version." >&2
  exit 1
fi

bash scripts/prepare-model.sh
mkdir -p dist
staging="$(mktemp -d "$root/dist/.pack.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
package_dir="$staging/package"
mkdir "$package_dir"
node - "$package_dir" <<'JS'
const fs = require('node:fs');
const path = require('node:path');
const pkg = require('./package.json');
for (const item of ['package.json', 'LICENSE', 'README.md', ...pkg.files]) {
  const target = path.join(process.argv[2], item);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.cpSync(item, target, {
    recursive: true,
    filter: source => path.resolve(source) !== path.resolve('ios/Resources'),
  });
}
JS

pack_variant() {
  local variant="$1"
  local output="kiwi-nlp-expo-$version-$variant.tgz"
  npm pack "$package_dir" --json --pack-destination "$staging" > "$staging/manifest.json"
  node - "$staging/manifest.json" "$variant" <<'JS'
const fs = require('node:fs');
const [pack] = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const variant = process.argv[3];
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
];
if (variant === 'offline') {
  required.push(
    'ios/Resources/KiwiExpoModel.bundle/cong.mdl',
    'ios/Resources/KiwiExpoModel.bundle/sj.morph',
  );
}
const missing = required.filter(file => !files.has(file));
if (missing.length) {
  console.error('Missing release files:\n' + missing.join('\n'));
  process.exitCode = 1;
}
if (variant === 'core' && [...files].some(file => file.startsWith('ios/Resources/'))) {
  console.error('The core variant contains model resources.');
  process.exitCode = 1;
}
JS
  mv "$staging/$archive" "$staging/$output"
}

pack_variant core
mkdir "$package_dir/ios/Resources"
cp -R ios/Resources/KiwiExpoModel.bundle "$package_dir/ios/Resources/"
pack_variant offline
cp ".kiwi-build/$model" "$staging/$model"
(
  cd "$staging"
  for asset in *.tgz; do
    shasum -a 256 "$asset" > "$asset.sha256"
  done
  shasum -a 256 -c ./*.sha256
)
mv "$staging"/*.tgz "$staging"/*.sha256 dist/
printf 'Created core, offline, and ConG model archives with SHA-256 files in dist/.\n'

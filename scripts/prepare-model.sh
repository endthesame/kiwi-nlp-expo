#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
work="$root/.kiwi-build"
metadata="$root/kiwi-upstream.json"
tag="$(node -p 'require(process.argv[1]).tag' "$metadata")"
repository="$(node -p 'require(process.argv[1]).repository' "$metadata")"
archive="$work/$(node -p 'require(process.argv[1]).modelArchive' "$metadata")"
bundle="$root/ios/Resources/KiwiExpoModel.bundle"
mkdir -p "$work"
checksum="$(node -p 'require(process.argv[1]).modelSha256' "$metadata")"
verify_archive() {
  printf '%s  %s\n' "$checksum" "$1" | shasum -a 256 -c
}

if [[ ! -f "$archive" ]] || ! verify_archive "$archive"; then
  partial="$(mktemp "$work/kiwi-model.XXXXXX")"
  trap 'rm -f "$partial"' EXIT
  curl -fL --retry 2 \
    "${repository%.git}/releases/download/$tag/${archive##*/}" \
    -o "$partial"
  verify_archive "$partial"
  mv "$partial" "$archive"
fi
mkdir -p "$bundle"
tar -xzf "$archive" --strip-components 3 -C "$bundle"
cat > "$bundle/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key>
  <string>dev.kiwiexpo.model</string>
  <key>CFBundleName</key>
  <string>KiwiExpoModel</string>
  <key>CFBundlePackageType</key>
  <string>BNDL</string>
  <key>CFBundleVersion</key>
  <string>1</string>
</dict>
</plist>
PLIST

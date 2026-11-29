#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" != Darwin ]]; then
    printf '%s\n' 'Building Aperture.app requires macOS and Xcode.' >&2
    exit 1
fi
configuration="${1:-debug}"
architecture="${2:-$(uname -m)}"
case "$configuration" in debug|release) ;; *) exit 64 ;; esac
case "$architecture" in
    universal) architectures=(--arch arm64 --arch x86_64) ;;
    arm64|x86_64) architectures=(--arch "$architecture") ;;
    *) exit 64 ;;
esac
build_args=(-c "$configuration" "${architectures[@]}" --product Aperture)
xcrun swift build "${build_args[@]}"
bin="$(xcrun swift build "${build_args[@]}" --show-bin-path)"
output="$(pwd)/.build/bundles/$configuration-$architecture"
app="$output/Aperture.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
install -m 755 "$bin/Aperture" "$app/Contents/MacOS/Aperture"
install -m 644 Resources/Info.plist "$app/Contents/Info.plist"
plutil -lint "$app/Contents/Info.plist"
artwork="$(mktemp -d "${TMPDIR:-/tmp}/aperture-artwork.XXXXXX")"
trap 'rm -rf "$artwork"' EXIT
xcrun swift Scripts/generate-artwork.swift "$artwork/Aperture.iconset" "$output/Install Aperture.png"
iconutil -c icns "$artwork/Aperture.iconset" -o "$app/Contents/Resources/Aperture.icns"
if [[ "$architecture" == universal ]]; then
    lipo -verify_arch arm64 x86_64 "$app/Contents/MacOS/Aperture"
else
    lipo -verify_arch "$architecture" "$app/Contents/MacOS/Aperture"
fi
codesign --force --sign - "$app"
codesign --verify --strict --verbose=2 "$app"
printf 'Built %s\n' "$app"

#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
architecture="${1:-universal}"
Scripts/build-app.sh release "$architecture"
bundle=".build/bundles/release-$architecture"
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$bundle/Aperture.app/Contents/Info.plist")"
mkdir -p release
stage="$(mktemp -d "${TMPDIR:-/tmp}/aperture-release.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/volume"
ditto "$bundle/Aperture.app" "$stage/volume/Aperture.app"
ln -s /Applications "$stage/volume/Applications"
install -m 644 "$bundle/Install Aperture.png" "$stage/volume/Install Aperture.png"
cat > "$stage/volume/Read Me.txt" <<'README'
Aperture Development Build
Drag Aperture.app onto the Applications shortcut.
macOS 14 or later. This is an ad hoc-signed local build.
README
name="Aperture-$version-$architecture-development.dmg"
hdiutil create -srcfolder "$stage/volume" -volname 'Aperture Development' -format UDZO "$stage/$name"
hdiutil verify "$stage/$name"
mv "$stage/$name" "release/$name"
(
    cd release
    shasum -a 256 "$name" > "$name.sha256"
)
printf 'Packaged release/%s\n' "$name"

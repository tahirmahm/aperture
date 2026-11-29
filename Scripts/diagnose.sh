#!/usr/bin/env bash
set -euo pipefail
uname -srm
if [[ "$(uname -s)" != Darwin ]]; then
    printf '%s\n' 'Aperture app builds require macOS with Xcode. The core tests can run on Linux with Swift 6.'
    command -v swift || true
    exit 1
fi
sw_vers
xcode-select --print-path
xcodebuild -version
xcrun --sdk macosx --show-sdk-version
xcrun swift --version
security find-identity -v -p codesigning
for tool in codesign hdiutil iconutil plutil lipo; do
    command -v "$tool"
done

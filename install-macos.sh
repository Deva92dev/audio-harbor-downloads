#!/bin/bash
set -euo pipefail

VERSION="0.1.2"
URL="https://github.com/Deva92dev/audio-harbor-downloads/releases/download/v${VERSION}/AudioHarbor_${VERSION}_aarch64.dmg"
SHA256="b0c6ac693239a4736ffbf171454071d5b72e256e2f722d494a1eebec4657c658"

if [ "$(uname -m)" != "arm64" ]; then
  echo "This build is for Apple Silicon (arm64)." >&2
  exit 1
fi

TMP="$(mktemp -d)"
MOUNT=""
cleanup() {
  if [ -n "$MOUNT" ] && [ -d "$MOUNT" ]; then
    hdiutil detach "$MOUNT" >/dev/null 2>&1 || true
  fi
  rm -rf "$TMP"
}
trap cleanup EXIT

echo "Downloading AudioHarbor ${VERSION}..."
curl -fL --progress-bar "$URL" -o "$TMP/AudioHarbor.dmg"

echo "Verifying SHA-256..."
ACTUAL="$(shasum -a 256 "$TMP/AudioHarbor.dmg" | awk '{print $1}')"
if [ "$ACTUAL" != "$SHA256" ]; then
  echo "Checksum mismatch: expected $SHA256, got $ACTUAL" >&2
  exit 1
fi

echo "Mounting..."
MOUNT="$(hdiutil attach "$TMP/AudioHarbor.dmg" -nobrowse -readonly | grep -o '/Volumes/.*' | head -1)"
if [ -z "$MOUNT" ] || [ ! -d "$MOUNT/AudioHarbor.app" ]; then
  echo "Could not find AudioHarbor.app in the DMG." >&2
  exit 1
fi

DEST="/Applications"
if [ ! -w "$DEST" ]; then
  DEST="$HOME/Applications"
fi
mkdir -p "$DEST"

echo "Installing to $DEST..."
rm -rf "$DEST/AudioHarbor.app"
cp -R "$MOUNT/AudioHarbor.app" "$DEST/"

echo "Removing quarantine and signing locally..."
xattr -dr com.apple.quarantine "$DEST/AudioHarbor.app" 2>/dev/null || true
codesign --force --deep --sign - "$DEST/AudioHarbor.app"

echo "Launching..."
open "$DEST/AudioHarbor.app"
echo "Done: $DEST/AudioHarbor.app"

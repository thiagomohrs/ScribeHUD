#!/usr/bin/env bash
set -euo pipefail

# ---------------------------------------------------------------------------
# ScribeHUD macOS Release Build Script
# Usage: ./Scripts/build_release.sh [VERSION]
# ---------------------------------------------------------------------------

VERSION="${1:-1.0.0}"
VERSION="${VERSION#v}"

cd "$(dirname "$0")/.."

echo "==> Building ScribeHUD v${VERSION}"
echo ""

# ---------------------------------------------------------------------------
# Step 1: Icon
# ---------------------------------------------------------------------------
if [[ ! -f "Resources/AppIcon.icns" ]]; then
    echo "==> [1/5] Generating AppIcon.icns..."
    chmod +x Scripts/generate_icon.swift
    ./Scripts/generate_icon.swift
else
    echo "==> [1/5] AppIcon.icns already exists, skipping generation."
fi

# ---------------------------------------------------------------------------
# Step 2: Universal Release Build
# ---------------------------------------------------------------------------
echo "==> [2/5] Building universal release binary..."
if ! swift build -c release --arch arm64 --arch x86_64; then
    echo "WARNING: Universal build failed (x86_64 cross-compile unavailable?). Falling back to native build."
    swift build -c release
fi

BIN_DIR=$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path 2>/dev/null) || \
    BIN_DIR=$(swift build -c release --show-bin-path)

echo "    Binary directory: ${BIN_DIR}"

# ---------------------------------------------------------------------------
# Step 3: Assemble dist/ScribeHUD.app
# ---------------------------------------------------------------------------
echo "==> [3/5] Assembling dist/ScribeHUD.app..."

APP_DIR="dist/ScribeHUD.app"
rm -rf "$APP_DIR"
mkdir -p "${APP_DIR}/Contents/MacOS"
mkdir -p "${APP_DIR}/Contents/Resources"

# Copy main binary
cp "${BIN_DIR}/ScribeHUD" "${APP_DIR}/Contents/MacOS/ScribeHUD"

# Copy icon
cp "Resources/AppIcon.icns" "${APP_DIR}/Contents/Resources/AppIcon.icns"

# Copy bundles
for bundle in "${BIN_DIR}"/*.bundle; do
    if [[ -d "$bundle" ]]; then
        cp -R "$bundle" "${APP_DIR}/Contents/Resources/"
    fi
done

# Copy modular Build & Guide JSON resources
if [[ -d "Sources/ScribeHUD/Resources/Builds" ]]; then
    cp -R "Sources/ScribeHUD/Resources/Builds" "${APP_DIR}/Contents/Resources/"
fi
if [[ -d "Sources/ScribeHUD/Resources/Guides" ]]; then
    cp -R "Sources/ScribeHUD/Resources/Guides" "${APP_DIR}/Contents/Resources/"
fi
for json_file in permanent_rewards_1_0.json anoints_1_0.json; do
    if [[ -f "Sources/ScribeHUD/Resources/${json_file}" ]]; then
        cp "Sources/ScribeHUD/Resources/${json_file}" "${APP_DIR}/Contents/Resources/"
    fi
done

# Copy Info.plist
cp "Sources/ScribeHUD/App/Info.plist" "${APP_DIR}/Contents/Info.plist"

# Update Info.plist via PlistBuddy
PLIST="${APP_DIR}/Contents/Info.plist"

/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${VERSION}" "$PLIST" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :CFBundleShortVersionString string ${VERSION}" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${VERSION}" "$PLIST" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :CFBundleVersion string ${VERSION}" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleIconFile AppIcon" "$PLIST" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :LSUIElement false" "$PLIST" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :LSUIElement bool false" "$PLIST"

# Ensure NSScreenCaptureUsageDescription is present
if ! /usr/libexec/PlistBuddy -c "Print :NSScreenCaptureUsageDescription" "$PLIST" &>/dev/null; then
    /usr/libexec/PlistBuddy -c "Add :NSScreenCaptureUsageDescription string ScribeHUD needs screen capture to display overlay information." "$PLIST"
fi

# ---------------------------------------------------------------------------
# Step 4: Codesign
# ---------------------------------------------------------------------------
echo "==> [4/5] Code signing..."
if [[ -n "${DEVELOPER_ID:-}" ]]; then
    echo "    Signing with Developer ID: ${DEVELOPER_ID}"
    codesign --deep --force --options runtime --sign "$DEVELOPER_ID" "$APP_DIR"
else
    echo "    No DEVELOPER_ID set, using ad-hoc signature."
    codesign --deep --force --sign - "$APP_DIR"
fi

# ---------------------------------------------------------------------------
# Step 5: DMG + SHA-256
# ---------------------------------------------------------------------------
echo "==> [5/5] Creating DMG and SHA-256..."

DMG_PATH="dist/ScribeHUD-${VERSION}-macOS.dmg"
STAGING_DIR=$(mktemp -d)

cp -R "$APP_DIR" "${STAGING_DIR}/ScribeHUD.app"
ln -s /Applications "${STAGING_DIR}/Applications"

hdiutil create \
    -volname "ScribeHUD" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$DMG_PATH"

rm -rf "$STAGING_DIR"

(cd dist && shasum -a 256 "ScribeHUD-${VERSION}-macOS.dmg" > "ScribeHUD-${VERSION}-macOS.dmg.sha256")

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
echo ""
echo "============================================"
echo "  ScribeHUD v${VERSION} — Release Artifacts"
echo "============================================"
echo ""
echo "  App bundle:  dist/ScribeHUD.app"
echo "  DMG:         dist/ScribeHUD-${VERSION}-macOS.dmg"
echo "  SHA-256:     dist/ScribeHUD-${VERSION}-macOS.dmg.sha256"
echo ""
echo "  SHA-256 checksum:"
echo "    $(cat "dist/ScribeHUD-${VERSION}-macOS.dmg.sha256")"
echo ""
echo "Done."

#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
DIST_DIR="${PROJECT_ROOT}/dist"
APP_BUNDLE="${DIST_DIR}/ScribeHUD.app"

cd "${PROJECT_ROOT}"

echo "==> Building ScribeHUD (release)..."
swift build -c release

echo "==> Creating app bundle structure..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

echo "==> Copying binary..."
cp .build/release/ScribeHUD "${APP_BUNDLE}/Contents/MacOS/ScribeHUD"

echo "==> Copying Info.plist..."
cp Sources/ScribeHUD/App/Info.plist "${APP_BUNDLE}/Contents/Info.plist"

echo "==> Copying resource bundles..."
for bundle in .build/release/*.bundle; do
    if [[ -d "${bundle}" ]]; then
        cp -R "${bundle}" "${APP_BUNDLE}/Contents/Resources/"
    fi
done

echo "==> Copying JSON resources..."
cp Sources/ScribeHUD/Resources/infernalist_minions_1_0.json "${APP_BUNDLE}/Contents/Resources/"

echo "==> Ad-hoc codesigning..."
codesign --force --deep --sign - "${APP_BUNDLE}"

echo ""
echo "✓ Build complete!"
echo ""
echo "  Run the app with:"
echo "    open dist/ScribeHUD.app"

#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
DIST_DIR="${PROJECT_ROOT}/dist"
APP_BUNDLE="${DIST_DIR}/ScribeHUD.app"

cd "${PROJECT_ROOT}"

echo "==> Building ScribeHUD (release)..."
swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"

echo "==> Creating app bundle structure..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

echo "==> Copying binary..."
cp "${BIN_DIR}/ScribeHUD" "${APP_BUNDLE}/Contents/MacOS/ScribeHUD"

echo "==> Copying Info.plist & AppIcon..."
cp Sources/ScribeHUD/App/Info.plist "${APP_BUNDLE}/Contents/Info.plist"
[[ -f Resources/AppIcon.icns ]] && cp Resources/AppIcon.icns "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"

echo "==> Copying resource bundles..."
for bundle in "${BIN_DIR}"/*.bundle; do
    if [[ -d "${bundle}" ]]; then
        cp -R "${bundle}" "${APP_BUNDLE}/Contents/Resources/"
    fi
done

echo "==> Copying JSON resources..."
[[ -d Sources/ScribeHUD/Resources/Builds ]] && cp -R Sources/ScribeHUD/Resources/Builds "${APP_BUNDLE}/Contents/Resources/"
[[ -d Sources/ScribeHUD/Resources/Guides ]] && cp -R Sources/ScribeHUD/Resources/Guides "${APP_BUNDLE}/Contents/Resources/"
for f in permanent_rewards_1_0.json anoints_1_0.json; do
    [[ -f "Sources/ScribeHUD/Resources/${f}" ]] && cp "Sources/ScribeHUD/Resources/${f}" "${APP_BUNDLE}/Contents/Resources/"
done

echo "==> Ad-hoc codesigning..."
codesign --force --deep --sign - "${APP_BUNDLE}"

echo ""
echo "✓ Build complete!"
echo ""
echo "  Run the app with:"
echo "    open dist/ScribeHUD.app"

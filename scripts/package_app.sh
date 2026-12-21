#!/usr/bin/env bash
set -euo pipefail

APP_NAME="NotchPocket"
BUNDLE_ID="com.notchpocket.app"
VERSION="${APP_VERSION:-1.0.0}"
BUILD_DIR="build"
DIST_DIR="dist"
APP_BUNDLE="${DIST_DIR}/${APP_NAME}.app"
DMG_STAGING="${BUILD_DIR}/dmg_staging"
DMG_PATH="${DIST_DIR}/${APP_NAME}-arm64.dmg"
ZIP_PATH="${DIST_DIR}/${APP_NAME}-arm64.zip"

echo "==> Building ${APP_NAME} (release, arm64)..."
swift build -c release --arch arm64

BIN_PATH="$(swift build -c release --arch arm64 --show-bin-path)/${APP_NAME}"
if [[ ! -f "${BIN_PATH}" ]]; then
    echo "ERROR: Built binary not found at ${BIN_PATH}" >&2
    exit 1
fi

echo "==> Generating AppIcon.icns..."
mkdir -p "${BUILD_DIR}" "${DIST_DIR}"
swift scripts/generate_icon.swift

echo "==> Assembling ${APP_BUNDLE}..."
rm -rf "${APP_BUNDLE}" "${DMG_STAGING}" "${DMG_PATH}" "${ZIP_PATH}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"
cp "${BIN_PATH}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
chmod +x "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
cp "${BUILD_DIR}/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"

cat > "${APP_BUNDLE}/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key>
    <string>NotchPocket</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSCalendarsFullAccessUsageDescription</key>
    <string>NotchPocket shows your upcoming calendar events in Next Up and Calendar.</string>
    <key>NSRemindersFullAccessUsageDescription</key>
    <string>NotchPocket shows your incomplete reminders alongside your calendar.</string>
    <key>NSAppleEventsUsageDescription</key>
    <string>NotchPocket controls Apple Music and Spotify playback from the Now Playing widget.</string>
</dict>
</plist>
EOF

echo "==> Ad-hoc code signing..."
codesign --force --deep --sign - "${APP_BUNDLE}"
codesign --verify --verbose "${APP_BUNDLE}"

echo "==> Creating ZIP archive..."
ditto -c -k --keepParent "${APP_BUNDLE}" "${ZIP_PATH}"

echo "==> Creating DMG image..."
mkdir -p "${DMG_STAGING}"
cp -R "${APP_BUNDLE}" "${DMG_STAGING}/${APP_NAME}.app"
ln -s /Applications "${DMG_STAGING}/Applications"

if ! hdiutil create -volname "${APP_NAME}" -srcfolder "${DMG_STAGING}" -ov -format UDZO "${DMG_PATH}"; then
    echo "Retrying hdiutil create..."
    sleep 2
    hdiutil create -volname "${APP_NAME}" -srcfolder "${DMG_STAGING}" -ov -format UDZO "${DMG_PATH}"
fi

rm -rf "${DMG_STAGING}"
ls -lh "${DIST_DIR}"
echo "==> Done! Artifacts ready in ${DIST_DIR}/"

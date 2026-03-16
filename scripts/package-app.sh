#!/usr/bin/env bash
set -euo pipefail

APP_NAME="${APP_NAME:-WorktreeManager}"
BUNDLE_ID="${BUNDLE_ID:-com.local.worktreemanager}"
VERSION="${VERSION:-0.1.0}"
MIN_SYSTEM_VERSION="${MIN_SYSTEM_VERSION:-13.0}"
BUILD_CONFIGURATION="${BUILD_CONFIGURATION:-release}"
OUTPUT_DIR="${OUTPUT_DIR:-dist}"
APP_BUNDLE_PATH="${OUTPUT_DIR}/${APP_NAME}.app"
ZIP_PATH="${OUTPUT_DIR}/${APP_NAME}.zip"
ICON_SOURCE="${ICON_SOURCE:-Assets/icon.png}"
ICON_BASENAME="AppIcon"

echo "Building ${APP_NAME} (${BUILD_CONFIGURATION})..."
swift build -c "${BUILD_CONFIGURATION}"

EXECUTABLE_PATH=""
while IFS= read -r candidate; do
  EXECUTABLE_PATH="${candidate}"
  break
done < <(find .build -type f -name "${APP_NAME}" -path "*/${BUILD_CONFIGURATION}/*" | sort)

if [[ -z "${EXECUTABLE_PATH}" ]]; then
  echo "Could not locate built executable for ${APP_NAME}."
  exit 1
fi

rm -rf "${APP_BUNDLE_PATH}" "${ZIP_PATH}"
mkdir -p "${APP_BUNDLE_PATH}/Contents/MacOS"
mkdir -p "${APP_BUNDLE_PATH}/Contents/Resources"

cp "${EXECUTABLE_PATH}" "${APP_BUNDLE_PATH}/Contents/MacOS/${APP_NAME}"
chmod +x "${APP_BUNDLE_PATH}/Contents/MacOS/${APP_NAME}"

if [[ -f "${ICON_SOURCE}" ]]; then
  echo "Generating ${ICON_BASENAME}.icns from ${ICON_SOURCE}..."
  ICONSET_DIR="$(mktemp -d)/${ICON_BASENAME}.iconset"
  mkdir -p "${ICONSET_DIR}"

  sips -z 16 16     "${ICON_SOURCE}" --out "${ICONSET_DIR}/icon_16x16.png" >/dev/null
  sips -z 32 32     "${ICON_SOURCE}" --out "${ICONSET_DIR}/icon_16x16@2x.png" >/dev/null
  sips -z 32 32     "${ICON_SOURCE}" --out "${ICONSET_DIR}/icon_32x32.png" >/dev/null
  sips -z 64 64     "${ICON_SOURCE}" --out "${ICONSET_DIR}/icon_32x32@2x.png" >/dev/null
  sips -z 128 128   "${ICON_SOURCE}" --out "${ICONSET_DIR}/icon_128x128.png" >/dev/null
  sips -z 256 256   "${ICON_SOURCE}" --out "${ICONSET_DIR}/icon_128x128@2x.png" >/dev/null
  sips -z 256 256   "${ICON_SOURCE}" --out "${ICONSET_DIR}/icon_256x256.png" >/dev/null
  sips -z 512 512   "${ICON_SOURCE}" --out "${ICONSET_DIR}/icon_256x256@2x.png" >/dev/null
  sips -z 512 512   "${ICON_SOURCE}" --out "${ICONSET_DIR}/icon_512x512.png" >/dev/null
  sips -z 1024 1024 "${ICON_SOURCE}" --out "${ICONSET_DIR}/icon_512x512@2x.png" >/dev/null

  iconutil -c icns "${ICONSET_DIR}" -o "${APP_BUNDLE_PATH}/Contents/Resources/${ICON_BASENAME}.icns"
  rm -rf "$(dirname "${ICONSET_DIR}")"
else
  echo "Icon source not found at ${ICON_SOURCE}; packaging without custom icon."
fi

cat > "${APP_BUNDLE_PATH}/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleExecutable</key>
  <string>${APP_NAME}</string>
  <key>CFBundleIdentifier</key>
  <string>${BUNDLE_ID}</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleIconFile</key>
  <string>${ICON_BASENAME}</string>
  <key>CFBundleName</key>
  <string>${APP_NAME}</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>${VERSION}</string>
  <key>CFBundleVersion</key>
  <string>${VERSION}</string>
  <key>LSMinimumSystemVersion</key>
  <string>${MIN_SYSTEM_VERSION}</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
PLIST

if [[ -n "${SIGNING_IDENTITY:-}" ]]; then
  echo "Signing app bundle with identity: ${SIGNING_IDENTITY}"
  codesign --force --deep --options runtime --timestamp --sign "${SIGNING_IDENTITY}" "${APP_BUNDLE_PATH}"
else
  echo "Applying ad-hoc signature for local use."
  codesign --force --deep --sign - "${APP_BUNDLE_PATH}"
fi

echo "Creating zip archive..."
ditto -c -k --keepParent "${APP_BUNDLE_PATH}" "${ZIP_PATH}"

echo "Created app bundle: ${APP_BUNDLE_PATH}"
echo "Created zip archive: ${ZIP_PATH}"

#!/usr/bin/env bash
set -euo pipefail

APP_NAME="${APP_NAME:-WorktreeManager}"
OUTPUT_DIR="${OUTPUT_DIR:-dist}"
APP_BUNDLE_PATH="${OUTPUT_DIR}/${APP_NAME}.app"
ZIP_PATH="${OUTPUT_DIR}/${APP_NAME}.zip"
KEYCHAIN_PROFILE="${KEYCHAIN_PROFILE:-}"

if [[ -z "${KEYCHAIN_PROFILE}" ]]; then
  echo "Set KEYCHAIN_PROFILE to a configured notarytool profile name."
  echo "Example: KEYCHAIN_PROFILE=my-notary-profile scripts/notarize-app.sh"
  exit 1
fi

if [[ ! -f "${ZIP_PATH}" ]]; then
  echo "Zip archive not found at ${ZIP_PATH}. Run scripts/package-app.sh first."
  exit 1
fi

echo "Submitting ${ZIP_PATH} for notarization..."
xcrun notarytool submit "${ZIP_PATH}" --keychain-profile "${KEYCHAIN_PROFILE}" --wait

echo "Stapling notarization ticket to ${APP_BUNDLE_PATH}..."
xcrun stapler staple "${APP_BUNDLE_PATH}"

echo "Validating Gatekeeper acceptance..."
spctl -a -t exec -vv "${APP_BUNDLE_PATH}"

echo "Notarization complete."

#!/bin/bash
# Builds Cove.dmg for your website.
#
#   ./make-dmg.sh test      → quick DMG for friends/testers (no Apple account needed;
#                              they'll need System Settings › Privacy & Security › Open Anyway once)
#   ./make-dmg.sh release   → signed + notarized DMG that opens with no warnings
#                              (needs the Apple Developer Program + one-time setup below)
#
# One-time setup for "release":
#   1. Xcode › Settings › Accounts: sign in with your developer Apple Account,
#      then Manage Certificates › + › "Developer ID Application".
#   2. Make an app-specific password at account.apple.com › Sign-In and Security.
#   3. In Terminal, save your notary login once (replace the parts in <>):
#        xcrun notarytool store-credentials "cove-notary" --apple-id <you@icloud.com> --team-id <TEAMID> --password <app-specific-password>
#   4. Put your Team ID below.
TEAM_ID="${TEAM_ID:-YOURTEAMID}"

set -euo pipefail
MODE="${1:-test}"
cd "$(dirname "$0")"

# Use the full Xcode (not just the command line tools) even if macOS points somewhere else.
if ! xcodebuild -version >/dev/null 2>&1; then
  XCODE=$(ls -d /Applications/Xcode*.app 2>/dev/null | head -1)
  [ -n "$XCODE" ] && export DEVELOPER_DIR="$XCODE/Contents/Developer"
fi
xcodebuild -version >/dev/null 2>&1 || { echo "Couldn't find Xcode in Applications."; exit 1; }

PROJECT=$(ls -d *.xcodeproj | head -1)
SCHEME="${SCHEME:-Cove}"   # the app target in Xcode
BUILD="$PWD/build"
APP_NAME="Cove"
VERSION=$(date +%Y.%m.%d)
rm -rf "$BUILD" && mkdir -p "$BUILD"

echo "▸ Building $APP_NAME ($MODE)…"
if [ "$MODE" = "release" ]; then
  [ "$TEAM_ID" = "YOURTEAMID" ] && { echo "Set TEAM_ID at the top of this script first."; exit 1; }
  xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
    -archivePath "$BUILD/Cove.xcarchive" archive \
    DEVELOPMENT_TEAM="$TEAM_ID" CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Developer ID Application" \
    ENABLE_HARDENED_RUNTIME=YES CONFIGURATION_BUILD_DIR="$BUILD/Release" -quiet
  cat > "$BUILD/export.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>developer-id</string>
  <key>teamID</key><string>$TEAM_ID</string>
  <key>signingStyle</key><string>manual</string>
</dict></plist>
PLIST
  xcodebuild -exportArchive -archivePath "$BUILD/Cove.xcarchive" -exportOptionsPlist "$BUILD/export.plist" -exportPath "$BUILD/export" -quiet
  APP="$BUILD/export/$APP_NAME.app"
else
  xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
    CONFIGURATION_BUILD_DIR="$BUILD/Release" CODE_SIGN_IDENTITY="-" -quiet build
  APP="$BUILD/Release/$APP_NAME.app"
fi

echo "▸ Making the DMG…"
STAGE="$BUILD/dmg"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"     # drag-to-install
DMG="$BUILD/$APP_NAME-$VERSION.dmg"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null

if [ "$MODE" = "release" ]; then
  echo "▸ Signing and sending to Apple for notarization (a few minutes)…"
  codesign --sign "Developer ID Application" --timestamp "$DMG"
  xcrun notarytool submit "$DMG" --keychain-profile "cove-notary" --wait
  xcrun stapler staple "$DMG"
  spctl -a -t open --context context:primary-signature -v "$DMG" && echo "✓ Gatekeeper accepts it"
fi

echo ""
echo "✓ Done: $DMG"
echo "  Upload it to your website, then update update.json so testers see the new version."
open "$BUILD"

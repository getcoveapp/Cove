#!/bin/bash
# Double-click to send an update to everyone who has Cove.
# Makes: update.json + Cove-<version>.zip (for auto-updates) and Cove-<version>.dmg (for new people).
# Then upload all three to the same folder on your website.
cd "$(dirname "$0")"
set -e
pause() { echo ""; read -n 1 -s -r -p "Press any key to close this window."; }
trap 'echo ""; echo "❌ Something went wrong. Copy the text above and send it to Claude."; pause' ERR

# Use the full Xcode even if macOS points at the command line tools.
if ! xcodebuild -version >/dev/null 2>&1; then
  XCODE=$(ls -d /Applications/Xcode*.app 2>/dev/null | head -1)
  [ -n "$XCODE" ] && export DEVELOPER_DIR="$XCODE/Contents/Developer"
fi

PROJECT=$(ls -d *.xcodeproj | head -1)
PROJFILE="$PROJECT/project.xcproj"
CONFIG=$(ls */CoveConfig.swift | head -1)

# Where your update.json lives (from CoveConfig.swift).
FEED=$(grep -o 'updateFeedURL: URL? = URL(string: "[^"]*")' "$CONFIG" | sed -E 's/.*"(.*)".*/\1/' || true)
if [ -z "$FEED" ]; then
  echo "First, set your update address in $CONFIG, for example:"
  echo '  static let updateFeedURL: URL? = URL(string: "https://yourname.github.io/cove/update.json")'
  pause; exit 1
fi
BASE="${FEED%/*}"

# 1. New version number (1.1 → 1.2)
OLD=$(grep -o '"MARKETING_VERSION": "[^"]*"' "$PROJFILE" | head -1 | sed -E 's/.*: "(.*)"/\1/')
MAJOR=${OLD%%.*}; MINOR=${OLD#*.}; MINOR=${MINOR%%.*}
NEW="$MAJOR.$((MINOR + 1))"
read -r -p "Current version is $OLD. New version [$NEW]: " ANSWER
NEW="${ANSWER:-$NEW}"
BUILDNUM=$(grep -o '"CURRENT_PROJECT_VERSION": "[^"]*"' "$PROJFILE" | head -1 | sed -E 's/.*: "(.*)"/\1/')
BUILDNUM=$(( ${BUILDNUM:-1} + 1 ))

echo ""
echo "What's new in $NEW? Type one change per line. Press Return on an empty line when done."
mkdir -p updates
: > updates/notes.txt
while IFS= read -r line; do [ -z "$line" ] && break; echo "$line" >> updates/notes.txt; done

sed -i '' -E "s/\"MARKETING_VERSION\": \"[^\"]*\"/\"MARKETING_VERSION\": \"$NEW\"/" "$PROJFILE"
sed -i '' -E "s/\"CURRENT_PROJECT_VERSION\": \"[^\"]*\"/\"CURRENT_PROJECT_VERSION\": \"$BUILDNUM\"/" "$PROJFILE"

# 2. Build it
echo ""
echo "▸ Building Cove $NEW (about a minute)…"
rm -rf build/Release
xcodebuild -project "$PROJECT" -scheme Cove -configuration Release \
  CONFIGURATION_BUILD_DIR="$PWD/build/Release" CODE_SIGN_IDENTITY="-" -quiet build
APP="build/Release/Cove.app"

# 3. Zip + sign (auto-update) and DMG (new downloads)
echo "▸ Packaging…"
ZIP="updates/Cove-$NEW.zip"
rm -f "$ZIP" && ditto -c -k --keepParent "$APP" "$ZIP"
xcrun swift tools/sign-update.swift "$ZIP" "$NEW" "$BASE/Cove-$NEW.zip" updates/notes.txt Keys/cove-private-key.txt updates/update.json

rm -rf build/dmg && mkdir -p build/dmg && cp -R "$APP" build/dmg/ && ln -s /Applications build/dmg/Applications
hdiutil create -volname Cove -srcfolder build/dmg -ov -format UDZO "updates/Cove-$NEW.dmg" >/dev/null
cp "updates/Cove-$NEW.dmg" updates/Cove.dmg   # always-latest link for your download button
rm updates/notes.txt

trap - ERR
echo ""
echo "✅ Cove $NEW is ready!"
echo "   Upload everything in the 'updates' folder to: $BASE/"
echo "   Everyone with Cove gets it automatically within a few hours (or right away from Settings › Updates)."
open updates
pause

#!/bin/bash
# Double-click this file in Finder to build Cove.dmg for testers.
cd "$(dirname "$0")"
echo "Building Cove for testers. This takes about a minute…"
echo ""
if ./make-dmg.sh test; then
  echo ""
  echo "✅ All done! The DMG is in the window that just opened (the build folder)."
else
  echo ""
  echo "❌ Something went wrong. Copy the red text above and send it to Claude."
fi
echo ""
read -n 1 -s -r -p "Press any key to close this window."

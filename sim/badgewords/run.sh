#!/bin/bash
# Xcode's finger tests hang on iOS 27's simulator, so the Home Screen is driven from inside (sim/shim.m) and with simctl.
. sim/rig.sh; exec 2>&1
bash sim/apps/install.sh 2>/dev/null || exit 1
B=/tmp/rigapps/Badger.app; cp -R /tmp/rigapps/App05.app $B; xcrun --sdk iphonesimulator clang -arch arm64 -mios-simulator-version-min=17.0 -fobjc-arc -fmodules -w -framework UIKit -framework UserNotifications sim/badgewords/Badger.m -o $B/App
plutil -replace CFBundleIdentifier -string com.rig.badger $B/Info.plist; plutil -replace CFBundleDisplayName -string Badger $B/Info.plist; plutil -replace CFBundleName -string Badger $B/Info.plist; rm -rf $B/_CodeSignature; codesign -f -s - $B 2>/dev/null; xcrun simctl install $UDID $B
sleep 5; node sim/badgewords/test.js

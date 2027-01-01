#!/bin/bash
# Xcode's finger tests hang on iOS 27's simulator, so the Home Screen is driven from inside (sim/shim.m) and with simctl.
. sim/rig.sh; exec 2>&1; limit() { perl -e 'alarm shift; exec @ARGV' "$@"; }
B=/tmp/Badger.app; mkdir -p $B; xcrun --sdk iphonesimulator clang -arch arm64 -mios-simulator-version-min=17.0 -fobjc-arc -fmodules -w -framework UIKit -framework UserNotifications sim/badgewords/Badger.m -o $B/App; cp sim/apps/05.png "$B/Icon60x60@3x.png"
cat > $B/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>com.rig.badger</string><key>CFBundleExecutable</key><string>App</string><key>CFBundleName</key><string>Badger</string><key>CFBundleDisplayName</key><string>Badger</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleVersion</key><string>1</string><key>CFBundleShortVersionString</key><string>1</string><key>LSRequiresIPhoneOS</key><true/><key>MinimumOSVersion</key><string>17.0</string><key>CFBundleSupportedPlatforms</key><array><string>iPhoneSimulator</string></array><key>UIDeviceFamily</key><array><integer>1</integer></array><key>UILaunchScreen</key><dict/><key>UIApplicationSceneManifest</key><dict><key>UIApplicationSupportsMultipleScenes</key><false/></dict><key>CFBundleIcons</key><dict><key>CFBundlePrimaryIcon</key><dict><key>CFBundleIconFiles</key><array><string>Icon60x60</string></array></dict></dict></dict></plist>
P
codesign -f -s - $B 2>/dev/null; limit 90 xcrun simctl install $UDID $B && echo "Badger installed" || echo "Badger could not be installed"
sleep 3; node sim/badgewords/test.js

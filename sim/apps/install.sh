#!/bin/bash
# Twenty tiny apps, "App 01" ... "App 20" (com.rig.app01 ...), so there is something to fill a dock with.
set -e; T=/tmp/rigapps; mkdir -p $T
xcrun --sdk iphonesimulator clang -arch arm64 -mios-simulator-version-min=17.0 -fobjc-arc -fmodules -framework UIKit sim/apps/main.m -o $T/bin
for i in $(seq -w 1 20); do A=$T/App$i.app; mkdir -p $A; cp $T/bin $A/App; cp sim/apps/$i.png "$A/Icon60x60@3x.png"
cat > $A/Info.plist <<P
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>com.rig.app$i</string><key>CFBundleExecutable</key><string>App</string><key>CFBundleName</key><string>App $i</string><key>CFBundleDisplayName</key><string>App $i</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleVersion</key><string>1</string><key>CFBundleShortVersionString</key><string>1</string><key>LSRequiresIPhoneOS</key><true/><key>MinimumOSVersion</key><string>17.0</string><key>CFBundleSupportedPlatforms</key><array><string>iPhoneSimulator</string></array><key>UIDeviceFamily</key><array><integer>1</integer></array><key>UILaunchScreen</key><dict/><key>UIApplicationSceneManifest</key><dict><key>UIApplicationSupportsMultipleScenes</key><false/></dict><key>CFBundleIcons</key><dict><key>CFBundlePrimaryIcon</key><dict><key>CFBundleIconFiles</key><array><string>Icon60x60</string></array></dict></dict></dict></plist>
P
codesign -f -s - $A 2>/dev/null; xcrun simctl install $UDID $A; done; echo "20 apps installed"

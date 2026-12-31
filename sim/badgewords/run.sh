#!/bin/bash
. sim/rig.sh; exec 2>&1; fail=0
bash sim/apps/install.sh || exit 1
command -v xcodegen >/dev/null || brew install -q xcodegen >/dev/null
(cd sim/badgewords/ui && xcodegen generate -q)
xcrun simctl spawn $UDID launchctl unsetenv DYLD_INSERT_LIBRARIES
xcodebuild test -project sim/badgewords/ui/Words.xcodeproj -scheme Words -destination "id=$UDID" -derivedDataPath /tmp/dd -parallel-testing-enabled NO > $RIG/xcodebuild.txt 2>&1 || fail=1
cat $RIG/ui.txt 2>/dev/null || tail -40 $RIG/xcodebuild.txt
grep -E "error:" $RIG/xcodebuild.txt | head -30; tail -c 60000 $RIG/xcodebuild.txt > $RIG/x && mv $RIG/x $RIG/xcodebuild.txt
echo "--- dark mode, then a respring without the tweak"
xcrun simctl ui $UDID appearance dark; sleep 3; shot 50-dark; xcrun simctl ui $UDID appearance light
xcrun simctl spawn $UDID launchctl setenv DYLD_INSERT_LIBRARIES $RIG/shim.dylib; sb_restart || fail=1; shot 51-after-respring
echo "=== views"; js "rigStart()"; js "const v=views('SBIconView').find(v=>v.icon()&&v.icon().badgeValue()>0&&v.labelView()); v?rigTree(v):'none'"
for c in PLKLegibilityView SBIconPLKLegibilityView; do js "rigMethods('$c','')"; done > $RIG/methods.txt
exit $fail

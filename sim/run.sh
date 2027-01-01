#!/bin/bash
. sim/rig.sh; exec 2>&1; fail=0
bash sim/apps/install.sh || exit 1
if [ "$1" = inside ]; then bash sim/inside.sh; exit $?; fi
command -v xcodegen >/dev/null || brew install -q xcodegen >/dev/null
(cd sim/ui && xcodegen generate -q)
xcrun simctl spawn $UDID launchctl unsetenv DYLD_INSERT_LIBRARIES
xcodebuild test -project sim/ui/Rig.xcodeproj -scheme Rig -destination "id=$UDID" -derivedDataPath /tmp/dd -parallel-testing-enabled NO -only-testing:DockTests/DockTests/${2:-test1_Dock} > /tmp/sbrig/xcodebuild.txt 2>&1 || fail=1
cat $RIG/ui.txt 2>/dev/null || tail -40 $RIG/xcodebuild.txt
grep -E "error:|Test Suite|crash" $RIG/xcodebuild.txt | head -30; tail -c 60000 $RIG/xcodebuild.txt > $RIG/x && mv $RIG/x $RIG/xcodebuild.txt
echo "--- a respring with a full dock, tweak not loaded"
js "const M=views('SBDockIconListView')[0].model(); 'before: '+M.numberOfIcons()+' '+M.icons().map(i=>i.uniqueIdentifier()).join(' ')"
sleep 6; xcrun simctl spawn $UDID launchctl setenv DYLD_INSERT_LIBRARIES /tmp/sbrig/shim.dylib; sb_restart || fail=1
js "const M=views('SBDockIconListView')[0].model(); 'after: '+M.numberOfIcons()+' grid '+M.gridSize()+' '+M.icons().map(i=>i.uniqueIdentifier()).join(' ')"
js "const R=cls('SBIconController').sharedInstance().iconManager().iconModel().rootFolder(); 'pages: '+R.lists().map(l=>l.icons().map(i=>i.uniqueIdentifier()).join(' ')).join(' | ')"
shot 50-after-respring
js "rigStart()"; sleep 3; shot 51-tweak-again
js "const M=views('SBDockIconListView')[0].model(); 'tweak again: '+M.numberOfIcons()+' '+M.icons().map(i=>i.uniqueIdentifier()).join(' ')"
xcrun simctl ui $UDID appearance dark; sleep 3; shot 52-dark
exit $fail

# Functions for the test scripts: js <code>, shot <name>, sb_restart
export RIG=/tmp/sbrig
js() { rm -f $RIG/out.txt; printf '{%s}' "$1" > $RIG/cmd.tmp; mv $RIG/cmd.tmp $RIG/cmd.js; for i in $(seq 1 200); do [ -f $RIG/out.txt ] && { cat $RIG/out.txt; echo; return 0; }; sleep 0.1; done; echo "NO ANSWER FROM SPRINGBOARD"; return 1; }
shot() { xcrun simctl io "$UDID" screenshot --type=png "$RIG/shots/$1.png" >/dev/null 2>&1 || echo "no screenshot $1"; }
sb_restart() { before=$(grep -c 'SHIM. ready' $RIG/log.txt 2>/dev/null || true); xcrun simctl spawn "$UDID" launchctl kickstart -k user/foreground/com.apple.SpringBoard 2>&1 || xcrun simctl spawn "$UDID" launchctl stop com.apple.SpringBoard; for i in $(seq 1 120); do now=$(grep -c 'SHIM. ready' $RIG/log.txt 2>/dev/null || true); [ "${now:-0}" -gt "${before:-0}" ] && { sleep 4; return 0; }; sleep 1; done; echo "SPRINGBOARD DID NOT COME BACK WITH THE STAND-IN"; return 1; }

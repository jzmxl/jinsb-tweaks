#!/bin/bash
# Xcode's finger tests hang on iOS 27's simulator, so the Home Screen is driven from inside (sim/everybutton/shim.m) and with simctl.
# GitHub's Macs lock up now and then: what is known so far is pushed every 40 seconds, and everything ends after 20 minutes.
live() { export GIT_INDEX_FILE=/tmp/live-index; rm -f /tmp/sbrig/*.dylib.bak; git --work-tree=/tmp/sbrig add -A -f . && T=$(git write-tree) && C=$(git -c user.name=ci -c user.email=ci@localhost commit-tree -m "Live $1 of $GITHUB_SHA" $T) && git push -qf origin $C:refs/heads/sim-live-everybutton-$1; }
(while sleep 40; do live $1 >/dev/null 2>&1; done) & W=$!
perl -e 'alarm 1200; exec @ARGV' node sim/everybutton/test.js $1 2>&1 | tee /tmp/sbrig/live.txt; r=${PIPESTATUS[0]}
kill $W; rm -f /tmp/sbrig/shim.dylib; live $1 2>&1 | tail -2; exit $r

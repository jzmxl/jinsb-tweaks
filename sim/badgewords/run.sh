#!/bin/bash
# Xcode's finger tests hang on iOS 27's simulator, so the Home Screen is driven from inside (sim/shim.m) and with simctl.
exec node sim/badgewords/test.js 2>&1

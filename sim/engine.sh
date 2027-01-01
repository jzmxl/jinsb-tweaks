#!/bin/sh
# Takes the parts of jinsb's own script engine that need no iPhone (values, messages, the prelude), so the tweak
# meets the same rules in the simulator. Usage: engine.sh <jinsb checkout> <output folder>
set -e
S="$1/jinsb/Script.m"
sed -n '/^\/\/ -* values -*/,/^\/\/ -* hooks -*/p' "$S" | sed "s/js_send(/send(/g" > "$2/engine_values.inc"
sed -n '/^static NSString \*const kPrelude/,/^"function log/p' "$S" > "$2/engine_prelude.inc"
grep -q "static JSValue \*send" "$2/engine_values.inc" && grep -q "function log" "$2/engine_prelude.inc"

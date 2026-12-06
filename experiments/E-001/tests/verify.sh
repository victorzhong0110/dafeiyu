#!/bin/sh
# Works from any directory. Godot can log a script error even when its process exits zero.
set -eu
cd "$(dirname "$0")/.."
log=$(mktemp)
trap 'rm -f "$log"' EXIT
run() {
    if ! godot --headless "$@" >"$log" 2>&1 || grep -Eq 'SCRIPT ERROR:|ERROR:|^FAIL' "$log"; then
        cat "$log" >&2
        exit 1
    fi
}
run --import
for suite in m1_routes kernel_routes; do
    run --script "res://tests/$suite.gd"
    grep -E '[0-9]+ assertions, 0 failures$' "$log"
done

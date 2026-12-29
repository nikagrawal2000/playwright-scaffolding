#!/usr/bin/env bash
# run-python.sh <script.py> [args...] -- run a hook with a real Python 3.
#
# macOS and Linux have python3. Windows usually has `python` or `py`, and
# its `python3` is often the Microsoft Store stub under WindowsApps, which
# exits non-zero without running anything; behind `|| exit 2` that blocked
# every write. No interpreter at all: say so and exit 2 (fail closed).
# `type -P -a` lists every match on PATH, so a stub found first does not hide
# a real interpreter later on PATH. No `while read ... < <(...)` loop here:
# it would replace stdin, and the hook would get an empty payload instead of
# Claude Code's JSON (an empty payload is let through).
set -f
IFS='
'
for py in python3 python py; do
    for p in $(type -P -a "$py" 2>/dev/null); do
        # WindowsApps holds both the Store stub (runs nothing) and a Python
        # installed from the Store (works): probe it. stdin is /dev/null so
        # the probe cannot read the hook's payload.
        case "$p" in
            *[Ww]indows[Aa]pps*)
                "$p" -c 'import sys; sys.exit(sys.version_info[0] != 3)' \
                    </dev/null >/dev/null 2>&1 || continue
                ;;
        esac
        exec "$p" "$@"
    done
done
echo "No Python 3 found (tried python3, python, py); the Constitution hooks need it." >&2
exit 2

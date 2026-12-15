#!/usr/bin/env bash
# exit 0 = no INTERNET permission, 1 = has it, 2 = could not check
sdk="${ANDROID_HOME:-$LOCALAPPDATA/Android/Sdk}"
aapt="$(ls "$sdk"/build-tools/*/aapt2 "$sdk"/build-tools/*/aapt2.exe 2>/dev/null | sort -V | tail -1)"
[ -n "$aapt" ] || { echo "aapt2 not found"; exit 2; }
out="$("$aapt" dump permissions "$1")" || exit 2
echo "$out" | grep -q 'android.permission.INTERNET' && { echo "FAIL: INTERNET present"; exit 1; }
echo "OK: no INTERNET permission"

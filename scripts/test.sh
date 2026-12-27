#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
source "$(dirname "$0")/common.sh"
version
build="$dir/build"
lib=$(realpath "${1:-$build/bin}")
runtime=$(mktemp -d /tmp/kwin-dnd.XXXXXXXX)
trap 'rm -rf -- "$runtime"' EXIT
unset WAYLAND_DISPLAY DISPLAY DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME
export HOME="$runtime" XDG_RUNTIME_DIR="$runtime" LD_LIBRARY_PATH="$lib"
export KWIN_EFFECTS_FORCE_ANIMATIONS=0 LIBGL_ALWAYS_SOFTWARE=1
ulimit -c 0
names=(TouchInput InputStackingOrder PointerInput StackingOrder MouseActions Dnd)
for name in "${names[@]}"; do
    binary="$build/bin/test$name"
    [[ -x "$binary" ]] || fail "缺少 $binary，请先运行 build.sh"
    ldd "$binary" > "$runtime/link"
    grep -F "libkwin.so.6 => $lib/libkwin.so.6 " "$runtime/link" || fail '测试没有加载指定的 KWin 库'
done
patched "$lib/libkwin.so.6" || fail '未检测到补丁标记'
timeout 90 dbus-run-session "$build/bin/testPointerInput" 'testMouseActionActiveWindow:click raise/110' > "$runtime/single.log" 2>&1 || { tail -20 "$runtime/single.log"; exit 1; }
grep -F 'PASS   :' "$runtime/single.log" | grep -F 'testMouseActionActiveWindow'
pattern="^kwin-test($(IFS='|'; echo "${names[*]}"))$"
ctest --test-dir "$build" --no-tests=error -R "$pattern" --timeout 150 --output-on-failure
log="$build/Testing/Temporary/LastTest.log"
[[ $(grep -c '^Totals:.* 0 failed,' "$log") == 6 ]] || fail '测试组不完整'
for case in active-drop active-cancel inactive-cancel; do
    grep -F 'PASS   :' "$log" | grep -F "sourceDoesNotRaiseOnDrag($case)"
done
grep '^Totals:' "$log"

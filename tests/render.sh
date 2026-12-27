#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Run the installed KWin in an isolated session before compiling the patched copy.
set -euo pipefail
runtime=$(mktemp -d)
trap 'rm -rf -- "$runtime"' EXIT
unset DISPLAY WAYLAND_DISPLAY SESSION_MANAGER XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME
export HOME="$runtime" XDG_RUNTIME_DIR="$runtime" LIBGL_ALWAYS_SOFTWARE=1
export KWIN_EFFECTS_FORCE_ANIMATIONS=0
# The stock executable requests CAP_SYS_NICE, outside the Docker bounding set.
# Use its exact contents without file capabilities for this virtual session only.
install -m755 /usr/bin/kwin_wayland "$runtime/kwin_wayland"
timeout 30 dbus-run-session -- bash -eu -c '
    "$HOME/kwin_wayland" --virtual --no-lockscreen --no-global-shortcuts --no-kactivities &
    pid=$!
    trap "kill $pid 2>/dev/null || true; wait $pid || true" EXIT
    for ((i=0; i<80; i++)); do
        kill -0 "$pid"
        if dbus-send --session --print-reply --dest=org.kde.KWin /KWin org.kde.KWin.supportInformation > "$HOME/info" 2>/dev/null; then
            grep -E "Compositing |renderer string:" "$HOME/info"
            grep -q "Compositing is active" "$HOME/info"
            exit
        fi
        sleep 0.25
    done
    echo "KWin did not respond on D-Bus" >&2
    exit 1
'

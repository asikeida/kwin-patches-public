#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Simulate a package replacement without touching the host notification service.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cp -r scripts "$tmp/"
export XDG_STATE_HOME="$tmp/state" NOTIFY_LOG="$tmp/log"
cat >> "$tmp/scripts/common.sh" <<'STUB'
pacman() { echo "kwin $TEST_VERSION"; }
patched() { [[ $MARKER == yes ]]; }
notify-send() { echo "$*" >> "$NOTIFY_LOG"; }
STUB
check="$tmp/scripts/check-version.sh"
export TEST_VERSION=6.8.4-3 MARKER=no
"$check" --notify
"$check" --notify
[[ $(wc -l < "$NOTIFY_LOG") == 1 ]]
TEST_VERSION=6.8.4-4 "$check" --notify
[[ $(wc -l < "$NOTIFY_LOG") == 2 ]]
MARKER=yes "$check" --notify
[[ ! -e $XDG_STATE_HOME/kwin-dnd/notified ]]
"$check" --notify
[[ $(wc -l < "$NOTIFY_LOG") == 3 ]]
echo 'Reminder checks passed'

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
pacman() {
    case $1 in
        -Q) echo "${TEST_PACKAGE:-kwin} $TEST_VERSION" ;;
        -Sddp) echo '6.8.4-3|digest|https://example.org/kwin|sig' ;;
        -T) [[ $2 == "kwin=6.8.4-3.1" && ${MATCH:-no} == yes ]] ;;
    esac
}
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
export TEST_PACKAGE=kwin-deferred-raise-bin TEST_VERSION=6.8.4-1
"$check" --notify
tail -1 "$NOTIFY_LOG" | grep -q kwin-deferred-raise-bin
MATCH=yes MARKER=yes "$check" --check >/dev/null
if MARKER=yes "$check" --check >/dev/null; then exit 1; fi
echo 'Reminder checks passed'

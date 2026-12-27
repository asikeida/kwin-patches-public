#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Test the actual entry points with disposable, offline packages. Never invoke sudo.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cp -r scripts patches install.sh update.sh "$tmp/"
cd "$tmp"
export FIX="$tmp/assets" LOCAL_VERSION=6.8.4-3
mkdir -p "$FIX" dist/6.8.4-3
echo original > dist/6.8.4-3/SHA256SUMS
cp patches/*.patch "$FIX/"
printf stock > "$FIX/stock"
printf patched > "$FIX/kwin-6.8.4-3.1-x86_64.pkg.tar.zst"
echo ok > "$FIX/TESTS.txt"
(cd "$FIX"; sha256sum *.zst *.patch TESTS.txt > SHA256SUMS)
cat >> scripts/common.sh <<'STUB'
pacman() {
    case $1 in
        -Sddp) echo "6.8.4-3|$(sha256sum "$FIX/stock" | cut -d' ' -f1)|https://example.test/stock|c2ln" ;;
        -Q) echo "kwin $LOCAL_VERSION" ;;
        -Qp) echo "kwin ${FAKE_PACKAGE:-6.8.4-3.1}" ;;
        *) exit 90 ;;
    esac
}
pacman-key() { [[ $1 == --verify && $(cat "$2") == sig && $(cat "$3") == stock && ${BAD_SIG:-0} == 0 ]]; }
patched() { return 0; }
curl() {
    local arg url=
    for arg; do
        if [[ $arg == https://* ]]; then url=$arg; fi
    done
    [[ $url == */kwin-6.8.4-3.1/* || $url == https://example.test/stock ]] || exit 91
    cp "$FIX/${url##*/}" "${!#}"
}
gh() { exit 92; }
sudo() { touch "$FIX/sudo"; exit 93; }
STUB
# Ubuntu runners lack pacman, while this test defines the commands as functions.
for action in install update; do
    "./$action.sh" --dry-run > log
    grep -q '预演通过' log
    LOCAL_VERSION=6.8.4-3.1 "./$action.sh" | grep -q '无需重复安装'
    if LOCAL_VERSION=6.7.0-1 "./$action.sh" --dry-run >/dev/null 2>&1; then exit 1; fi
    if "./$action.sh" --bogus >/dev/null 2>&1; then exit 1; fi
done
if BAD_SIG=1 ./install.sh --dry-run >/dev/null 2>&1; then exit 1; fi
if FAKE_PACKAGE=6.8.3-2 ./update.sh --dry-run >/dev/null 2>&1; then exit 1; fi
echo changed >> patches/deferred-dnd-raise.patch
if ./install.sh --dry-run >/dev/null 2>&1; then exit 1; fi
cp "$FIX/deferred-dnd-raise.patch" patches/
echo broken >> "$FIX/TESTS.txt"
if ./install.sh --dry-run >/dev/null 2>&1; then exit 1; fi
[[ $(cat dist/6.8.4-3/SHA256SUMS) == original && ! -e $FIX/sudo ]]
[[ -z $(find dist -name 'preview.*') ]]
echo 'Release installer checks passed'

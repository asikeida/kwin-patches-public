#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
export LC_ALL=C PATH=/usr/bin:/bin
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
repository=asikeida/kwin-patches-public
fail() { echo "错误：$*" >&2; exit 1; }
version() {
    local metadata
    metadata=$(pacman -Sddp --print-format '%v|%h|%l|%g' extra/kwin)
    IFS='|' read -r base digest url sig <<< "$metadata"
    [[ $(uname -m) == x86_64 && $base =~ ^([0-9]+\.[0-9]+\.[0-9]+)-([0-9]+)$ ]] || fail "不支持的架构或版本 $base"
    ver=${base%-*}
    release=${base##*-}
    custom=$base.1
    dir="$root/build/$base"
    [[ ${KWIN_RELEASE_BASE:-$base} == "$base" ]] || fail '检查期间软件源已变化，请重试'
    dist="${KWIN_PREVIEW_DIR:-$root/dist}/$base"
    pkg="kwin-$custom-x86_64.pkg.tar.zst"
    stock="kwin-$base-x86_64.pkg.tar.zst"
}
check_sum() {
    [[ $1 =~ ^[a-f0-9]{64}$ ]] || fail "缺少有效的 SHA-256 校验值"
    printf '%s  %s\n' "$1" "$2" | sha256sum -c -
}
download() {
    local link=$1 out=$2 expected=$3
    if [[ -f $out ]] && check_sum "$expected" "$out" >/dev/null 2>&1; then return; fi
    case "$link" in
        file:///var/cache/pacman/pkg/*) cp -- "${link#file://}" "$out.part" ;;
        https://*) curl --retry 3 --max-time 240 -fsSL --proto '=https' "$link" -o "$out.part" ;;
        *) fail "只接受 HTTPS 或 pacman 本地缓存：$link" ;;
    esac
    check_sum "$expected" "$out.part"
    mv -f -- "$out.part" "$out"
}
patched() {
    local symbols
    symbols=$(nm -DC --defined-only "$1" 2>/dev/null) || return 1
    grep -Fq ' T KWin::Window::cancelDelayedRaise()' <<< "$symbols"
}

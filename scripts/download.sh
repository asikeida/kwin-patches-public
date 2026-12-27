#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Explicit opt-in to the prebuilt package from the project release.
source "$(dirname "$0")/common.sh"
version
[[ $(pacman -Q kwin) == "kwin $base" || $(pacman -Q kwin) == "kwin $custom" ]] || fail '请先核对系统版本'
mkdir -p "$dist/rollback"
tmp=$(mktemp -d "$dist/download.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
tag="kwin-$custom"
assets=(SHA256SUMS "$pkg" deferred-dnd-raise.patch TESTS.txt)
url_base="https://github.com/$repository/releases/download/$tag"
fetch_public() {
    curl --retry 3 --connect-timeout 15 --max-time 240 --proto '=https' --proto-redir '=https' \
        -fsSL "$url_base/$1" -o "$tmp/$1"
}
for asset in "${assets[@]}"; do
    fetch_public "$asset" || fail "无法下载 $tag/$asset，请检查网络和 Release"
done
cd "$tmp"
for name in "$pkg" deferred-dnd-raise.patch TESTS.txt; do
    check_sum "$(awk -v p="$name" 'NF==2 && $2==p {print $1}' SHA256SUMS)" "$name"
done
cmp deferred-dnd-raise.patch "$root/patches/deferred-dnd-raise.patch" || fail "请检出对应版本的补丁：kwin-$custom"
[[ $(pacman -Qp "$pkg") == "kwin $custom" ]] || fail '版本不匹配'
backup="$dist/rollback/$stock"
download "$url" "$backup" "$digest"
printf '%s' "$sig" | base64 -d > "$backup.sig"
pacman-key --verify "$backup.sig" "$backup"
cp "$pkg" TESTS.txt deferred-dnd-raise.patch "$dist/"
mv SHA256SUMS "$dist/"
[[ -z ${KWIN_RELEASE_BASE:-} ]] || exit 0
echo '下载完成。运行 ./scripts/install.sh --dry-run 检查，或运行 ./scripts/install.sh 安装。'

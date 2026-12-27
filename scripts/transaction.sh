#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
source "$(dirname "$0")/common.sh"
action=${1:?}
shift
case ${1:-} in
    --dry-run|'') ;;
    --help|-h) echo "$action.sh [--dry-run]"; exit ;;
    *) fail "未知参数 $1" ;;
esac
version
installed=$(pacman -Q kwin)
installed=${installed#kwin }
[[ $installed == "$base" || $installed == "$custom" ]] || fail "禁止跨版本替换：当前 $installed，仓库 $base"
official="$dist/rollback/$stock"
case "$action" in
    install)
        if [[ ! -f $dist/SHA256SUMS ]]; then
            [[ -z ${KWIN_RELEASE_BASE:-} ]] || fail '下载的包缺少清单，停止安装'
            [[ ${1:-} != --dry-run ]] || fail '尚未构建，请先运行 build.sh'
            "$root/scripts/build.sh"
        fi
        file="$dist/$pkg"
        target=$custom
        # Only accept a manifest entry for this exact file.
        expected=$(awk -v p="$pkg" 'NF==2 && $2==p {print $1}' "$dist/SHA256SUMS")
        check_sum "$expected" "$file"
        cmp "$dist/deferred-dnd-raise.patch" "$root/patches/deferred-dnd-raise.patch" || fail '补丁已变化，请重新构建'
        ;;
    rollback)
        file=$official
        target=$base
        if [[ ! -f $file ]]; then
            file="/var/cache/pacman/pkg/$stock"
        fi
        ;;
    *) fail '未知操作' ;;
esac
if [[ $action == rollback ]]; then official=$file; fi
check_sum "$digest" "$official"
pacman-key --verify "$official.sig" "$official"
[[ $(pacman -Qp "$file") == "kwin $target" ]] || fail '包名或版本不匹配'
echo "kwin $installed → $target"
if [[ ${1:-} == --dry-run ]]; then echo "预演通过，不修改系统：$file"; exit 0; fi
[[ $(pacman -Q kwin) == "kwin $installed" ]] || fail '检查期间系统已更新，请重试'
if [[ -t 0 ]]; then
    sudo /usr/bin/pacman -U "$file"
else
    fail '请在终端中运行，以便确认 pacman 事务'
fi
[[ $(pacman -Q kwin) == "kwin $target" ]] || fail '安装版本不符'
pacman -Qkk kwin
if [[ $action == install ]]; then
    patched /usr/lib/libkwin.so.6 || fail '未找到补丁标记'
fi
echo '完成。请保存工作，注销再登录。'

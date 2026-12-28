#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
source "$(dirname "$0")/common.sh"
case ${1:-} in
    --notify|--check|'' ) ;;
    --help|-h) echo 'check-version.sh [--check|--notify]'; exit ;;
    *) fail "未知参数 $1" ;;
esac
# pacman -Q may resolve the virtual name to the installed provider.
record=$(pacman -Q kwin 2>/dev/null || pacman -Q kwin-deferred-raise-bin) || fail '未安装受支持的 KWin 包'
read -r package installed <<< "$record"
[[ $package == kwin || $package == kwin-deferred-raise-bin ]] || fail "不支持的提供者 $package"
if patched /usr/lib/libkwin.so.6; then active=yes; else active=no; fi
if [[ ${1:-} == --notify ]]; then
    state="${XDG_STATE_HOME:-$HOME/.local/state}/kwin-dnd"
    mkdir -p "$state"
    if [[ $active == yes ]]; then rm -f "$state/notified"; exit; fi
    [[ ! -f $state/notified || $(cat "$state/notified") != "$installed" ]] || exit 0
    hint="请在 $root 运行 ./update.sh 安装匹配版本。"
    if [[ $package != kwin ]]; then hint="请检查 $package 的版本和完整性。"; fi
    notify-send --app-name='KWin patches' 'KWin 拖放补丁未检测到' "当前磁盘版本 $package $installed。$hint"
    echo "$installed" > "$state/notified"
    exit
fi
echo "本机 $package $installed，磁盘上的补丁标记：$active"
version
echo "本地 pacman 数据库 extra/kwin $base，目标 $custom"
if [[ $package != kwin ]]; then
    if [[ $active == yes ]] && pacman -T "kwin=$custom" >/dev/null; then
        echo "已检测到匹配的 $package 补丁。"
        exit 0
    fi
    echo "请检查 $package 是否有匹配当前 Arch 版本的更新。"
    if [[ ${1:-} == --check ]]; then exit 2; fi
    exit 0
fi
if [[ $installed != "$base" && $installed != "$custom" ]]; then
    echo '本机与目标版本不一致，请先核对 Arch 完整更新。'
elif [[ $active == no ]]; then
    echo '当前库不含拖放补丁，可运行 ./update.sh 下载匹配包，或运行 ./scripts/install.sh 自行构建。'
else
    echo '已检测到补丁。若刚换过包，请保存工作并注销再登录。'
fi
if [[ ${1:-} == --check ]]; then [[ $active == yes && $installed == "$custom" ]] || exit 2; fi

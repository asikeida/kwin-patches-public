#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
source "$(dirname "$0")/common.sh"
case ${1:-} in
    --notify|--check|'' ) ;;
    --help|-h) echo 'check-version.sh [--check|--notify]'; exit ;;
    *) fail "未知参数 $1" ;;
esac
installed=$(pacman -Q kwin)
installed=${installed#kwin }
if patched /usr/lib/libkwin.so.6; then active=yes; else active=no; fi
if [[ ${1:-} == --notify ]]; then
    state="${XDG_STATE_HOME:-$HOME/.local/state}/kwin-dnd"
    mkdir -p "$state"
    if [[ $active == yes ]]; then rm -f "$state/notified"; exit; fi
    [[ ! -f $state/notified || $(cat "$state/notified") != "$installed" ]] || exit 0
    notify-send --app-name='KWin patches' 'KWin 拖放补丁未检测到' "当前磁盘版本 $installed。请在 $root 运行 ./update.sh 安装匹配版本。"
    echo "$installed" > "$state/notified"
    exit
fi
echo "本机 kwin $installed，磁盘上的补丁标记：$active"
version
echo "本地 pacman 数据库 extra/kwin $base，目标 $custom"
if [[ $installed != "$base" && $installed != "$custom" ]]; then
    echo '本机与目标版本不一致，请先核对 Arch 完整更新。'
elif [[ $active == no ]]; then
    echo '当前库不含拖放补丁，可运行 ./update.sh 下载匹配包，或运行 ./scripts/install.sh 自行构建。'
else
    echo '已检测到补丁。若刚换过包，请保存工作并注销再登录。'
fi
if [[ ${1:-} == --check ]]; then [[ $active == yes && $installed == "$custom" ]] || exit 2; fi

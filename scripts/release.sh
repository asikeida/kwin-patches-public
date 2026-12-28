#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
source "$(dirname "$0")/common.sh"
action=${1:?}
shift
[[ $action == install || $action == update ]] || fail '未知操作'
case "${1:-}" in
    -h|--help) echo "./$action.sh [--dry-run]  使用匹配的预编译包。预演只下载并校验，不安装。"; exit ;;
    ''|--dry-run) (( $# <= 1 )) || fail '参数过多' ;;
    *) fail "未知参数 $1" ;;
esac
(( EUID != 0 )) || fail '请使用普通用户运行，安装时才会请求 sudo'
for tool in pacman pacman-key curl nm flock; do
    command -v "$tool" >/dev/null || fail "缺少 $tool，请安装 pacman、curl、binutils 和 util-linux"
done
version
installed=$(pacman -Q kwin) || fail '请先安装 Arch 官方 kwin'
if [[ $installed == "kwin-deferred-raise-bin "* ]]; then
    fail '当前由 kwin-deferred-raise-bin 提供 KWin，请更新该包。恢复官方版本请用 sudo pacman -Syu extra/kwin'
fi
[[ $installed == "kwin $base" || $installed == "kwin $custom" ]] ||
    fail "当前 $installed 与本地 extra/kwin $base 不匹配，请先完成 Arch 全系统更新"
if [[ $installed == "kwin $custom" && ${1:-} != --dry-run ]] && patched /usr/lib/libkwin.so.6; then
    echo "$installed 已有补丁，无需重复安装。"
    exit 0
fi
if [[ $action == update && $# == 0 && -d "$root/.git" ]]; then
    cd "$root"
    case $(git remote get-url origin) in
        "https://github.com/$repository"|"https://github.com/$repository.git"|"git@github.com:$repository.git") ;;
        *) fail 'origin 与发布仓库不匹配，未自动更新。请手动检查源码后使用 ./install.sh' ;;
    esac
    [[ $(git branch --show-current) == main && -z $(git status --porcelain) ]] ||
        fail '自动更新需要干净的 main 分支。请先保存本地更改'
    git fetch --no-tags origin refs/heads/main
    git merge-base --is-ancestor HEAD FETCH_HEAD || fail '存在本地提交或分支已分叉，停止更新'
    if [[ $(git rev-parse HEAD) != "$(git rev-parse FETCH_HEAD)" ]]; then
        git merge --ff-only FETCH_HEAD
        exec "$root/install.sh"
    fi
fi
mkdir -p "$root/dist"
exec 8>"$root/dist/release.lock"
flock -n 8 || fail '另一个安装或更新正在进行'
# Keep previews isolated from previously built packages and rollback files.
if [[ ${1:-} == --dry-run ]]; then
    preview=$(mktemp -d "$root/dist/preview.XXXXXXXX")
    trap 'rm -rf -- "$preview"' EXIT
    export KWIN_PREVIEW_DIR="$preview"
else
    unset KWIN_PREVIEW_DIR
    [[ -t 0 ]] || fail '请在终端中运行，以便确认 pacman 事务'
fi
export KWIN_RELEASE_BASE="$base"
"$root/scripts/download.sh"
"$root/scripts/install.sh" "$@"

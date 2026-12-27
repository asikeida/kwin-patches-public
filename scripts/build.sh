#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
source "$(dirname "$0")/common.sh"
version
case ${1:-} in
    --prepare-only) ;;
    --help|-h) echo 'build.sh [--prepare-only]  (JOBS=6)'; exit ;;
    '') ;;
    *) fail "未知参数 $1" ;;
esac
[[ ${JOBS:-6} =~ ^[1-9][0-9]*$ ]] || fail 'JOBS 必须为正整数'
mkdir -p "$dir"
exec 9>"$dir/build.lock"
flock -n 9 || fail '已有构建正在运行'
"$root/scripts/prepare.sh"
[[ ${1:-} != --prepare-only ]] || exit 0
cd "$dir"
set +u
source /etc/makepkg.conf
set -u
export CFLAGS CXXFLAGS LDFLAGS
cmake -S src -B build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DKDE_INSTALL_LIBEXECDIR=lib \
    -DBUILD_TESTING=ON -DCMAKE_BUILD_TYPE=None -DCMAKE_AUTOGEN_PARALLEL=3
nice -n 8 ninja -C build -j"${JOBS:-6}" testTouchInput testInputStackingOrder testPointerInput testStackingOrder testMouseActions testDnd
"$root/scripts/test.sh"
"$root/archlinux/package.sh"

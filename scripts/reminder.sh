#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
source "$(dirname "$0")/common.sh"
units="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
id=kwin-dnd-check
case ${1:-} in
    enable)
        command -v notify-send >/dev/null || fail '需要 libnotify'
        mkdir -p "$units"
        [[ $root != *[\"\\%\$]* ]] || fail '仓库路径包含 systemd 特殊字符'
        for name in service timer; do
            f="$units/$id.$name"
            if [[ -e $f || -L $f ]]; then
                [[ ! -L $f ]] && grep -Fxq '# managed by kwin-patches' "$f" || fail "已存在其他配置：$f"
            fi
        done
        cat > "$units/$id.service" <<UNIT
# managed by kwin-patches
[Unit]
Description=Check KWin drag and drop patch
After=graphical-session.target
[Service]
Type=oneshot
ExecStart="$root/scripts/check-version.sh" --notify
UNIT
        cat > "$units/$id.timer" <<'UNIT'
# managed by kwin-patches
[Unit]
Description=Check for replaced KWin package every 15 minutes
[Timer]
OnStartupSec=2min
OnUnitActiveSec=15min
[Install]
WantedBy=timers.target
UNIT
        systemctl --user daemon-reload
        systemctl --user enable --now "$id.timer"
        systemctl --user start "$id.service"
        ;;
    disable)
        for name in service timer; do
            grep -Fxq '# managed by kwin-patches' "$units/$id.$name" || fail '未找到本项目创建的检查任务'
        done
        systemctl --user disable --now "$id.timer"
        rm "$units/$id.service" "$units/$id.timer"
        systemctl --user daemon-reload
        ;;
    *) echo 'reminder.sh enable|disable'; exit 1 ;;
esac

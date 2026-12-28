#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
cd "$(dirname "$0")/.."
for script in ./*.sh scripts/*.sh archlinux/*.sh pacman/*.sh tests/*.sh; do bash -n "$script"; done
git apply --numstat patches/deferred-dnd-raise.patch
python3 - <<'PY'
from pathlib import Path
import subprocess, tempfile
script=Path('archlinux/metadata.py').resolve()
with tempfile.TemporaryDirectory() as tmp:
    f=Path(tmp)/'stock.info'
    f.write_text("pkgname = kwin\npkgver = 6.9.2-10\narch = x86_64\npkgdesc = KWin's test\nurl = https://kde.org\ndepend = qt6-base\noptdepend = foo: test\n")
    args=['python3',str(script),'6.9.2','10']
    data=subprocess.check_output(args,cwd=tmp,text=True)
    assert "GPL-2.0-or-later" in data
    subprocess.run(['bash','-ec',data+'\n[[ $pkgrel == 10.1 && ${depends[0]} == qt6-base && ${optdepends[0]} == "foo: test" ]]'], check=True)
    assert subprocess.run(args[:-1]+['9'],cwd=tmp,capture_output=True).returncode != 0
PY
./tests/reminder.sh
python3 tests/notify.py
./tests/release.sh
./tests/repository.sh

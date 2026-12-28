# kwin-deferred-raise-bin

适用于 Arch Linux x86_64、Plasma Wayland。配方使用项目的公开 Release，安装完整 KWin。请先阅读 PKGBUILD，确认信任发布者、版本及校验值。软件包没有 Arch 官方签名。下载的包与上游补丁对应的源码均可在同一 Release 获取。

## 使用仓库里的配方

先完成系统全量更新并安装 base-devel 和 git。运行 `pacman -Si extra/kwin` 查看当前官方版本。此配方的 `pkgver=6.8.4`、`_kwinrel=3.1` 对应官方版本 `6.8.4-3`。如果官方版本已经更新，请等待配方适配或使用匹配的官方 KWin。不要单独降级桌面组件。

```bash
git clone https://github.com/asikeida/kwin-patches-public.git
cd kwin-patches-public/aur/kwin-deferred-raise-bin
less PKGBUILD
makepkg -si
```

使用普通用户运行。系统提示冲突时确认仅用 kwin-deferred-raise-bin 替换 kwin。如果提示移除其他桌面组件，请取消并检查依赖。保存工作，注销再登录。可用 `pacman -Q kwin-deferred-raise-bin` 确认安装，用仓库根目录的 `./scripts/check-version.sh --check` 核对补丁和版本。

## 更新与恢复

使用仓库里的配方时，在同一目录执行 `git pull --ff-only`，检查配方变更及兼容性后再运行 `makepkg -si`。若通过 AUR 助手安装，使用该助手更新。这个包有独立的包名，常规 pacman 系统更新不会从 AUR 获取它的新版本。需要通过 pacman 更新时可切换到[签名软件源](pacman.md)。不要混用本项目的一键安装、更新或回退脚本。

恢复官方包时执行 `sudo pacman -Syu extra/kwin`，核对事务后确认替换，保存工作并注销再登录。无需先卸载窗口管理器。

## 维护配方

1. 在 GitHub Release 核对对应的官方版本、二进制文件、SHA-256 及 TESTS.txt。同步运行依赖和可选依赖，核对提供的 kwin 版本。
2. 修改 PKGBUILD 的 pkgver、_kwinrel 和固定校验值。同一 pkgver 的新构建递增 pkgrel，新 pkgver 从 1 开始。生成 `.SRCINFO` 时运行 `makepkg --printsrcinfo > .SRCINFO`。
3. 运行 `makepkg --verifysource` 和 `makepkg -Cf`。以原版发布包和重打包产物为参数运行 `python3 ../../archlinux/verify.py 原包 新包`。检查替换和回退后再发布。
4. GitHub 定时任务发布 Release 和签名软件源。AUR 配方在独立 Git 仓库的 master 分支维护，仅提交 PKGBUILD、.SRCINFO 和 LICENSE。不要提交二进制文件。

# KWin Patches · 拖放时保持窗口层级

从后方 Dolphin 拖文件到前方窗口时，源窗口会留在原处。普通点击仍然能在松开左键时提升窗口。按 Esc 取消拖放后，这一次点击不会再触发提升。

适用于 **Arch Linux x86_64 / Plasma Wayland**。这是独立维护的非官方 KWin 补丁，已经验证的发行版基线为 `6.8.4-3`。其他版本需要重新构建、测试。补丁没有指定应用名单，应用仍需支持相应的拖放协议。

[English](README.en.md) · [版本与更新](docs/maintenance.md) · [补丁](patches/deferred-dnd-raise.patch) · [验证记录](docs/6.8.4.md)

## 通过 pacman 更新

[签名软件源](https://asikeida.github.io/kwin-patches-public/) 提供 `kwin-deferred-raise-bin`。请先按[配置与回退指南](docs/pacman.md)核对指纹、导入公钥并添加软件源，再运行 `sudo pacman -Syu kwin-dnd/kwin-deferred-raise-bin`。后续通过 `sudo pacman -Syu` 更新。以下安装方式任选一种。

## 使用 Arch 打包配方

[kwin-deferred-raise-bin](aur/kwin-deferred-raise-bin/PKGBUILD) 从公开 Release 下载固定版本的安装包并验证 SHA-256，无需编译 KWin。请先阅读[安装、更新与回退说明](docs/aur.md)。这种方式会与官方 kwin 冲突，和下面的直接安装方式二选一。

## 快速安装与更新

适用于使用官方 extra/kwin 的 Arch Linux x86_64。请先完成系统的常规全量更新。需要 git、curl、binutils、util-linux、pacman 和 sudo。以普通用户运行，只在终端确认 pacman 安装时提权。

```bash
git clone https://github.com/asikeida/kwin-patches-public.git
cd kwin-patches-public
./install.sh --dry-run     # 可选，下载到临时目录，校验后清理
./install.sh               # 下载匹配版本并安装
```

Release 通过 HTTPS 匿名下载，无需 GitHub 账号。请仅安装信任的发布者提供的包。校验和用于检查下载完整性，补丁包没有 Arch 官方签名。

系统更新替换补丁后，进入同一目录运行：

```bash
./update.sh
```

已安装匹配补丁时直接退出。需要安装时，更新脚本只对指向本仓库的干净 main 分支执行快进同步，然后运行新的安装入口。请先保存自己的修改。解压的源码目录不会自动同步。可用 `./update.sh --dry-run` 预演当前脚本的下载和校验，预演不会更新 Git、调用 sudo 或改动已保存的包。

两个入口都根据本地 pacman 数据库选择精确匹配的 [Release](https://github.com/asikeida/kwin-patches-public/releases)，验证包名、版本、补丁、SHA-256 和官方回退包签名。没有匹配包时请检查 [Actions](https://github.com/asikeida/kwin-patches-public/actions) 或按下文自行构建。安装或回退后请保存工作，注销并重新登录。

## 检查版本与试用

在本仓库根目录，以普通用户运行。使用本地 pacman 同步数据库，不会刷新软件源、锁定版本或改动桌面。

```bash
./scripts/check-version.sh
```

如果已检测到补丁，就可以直接试用。保持“点击提升活动窗口”开启，非活动窗口的左键操作设为“激活、传递点击、松开时提升”。让两个 Dolphin 窗口部分重叠，从后方窗口可见区域拖一个临时文件到重叠区。再测试 Esc 取消、普通单击及右键菜单。

## 从源码安装

安装或回退都会替换整个系统的 kwin 包。请先保存工作，核对包版本和回退文件，完成后注销再登录。不要在当前 Wayland 会话强制结束 KWin。

**从源码构建**。需要与当前系统完整更新配套的 Arch 环境。除已安装的 kwin 及其依赖外，请准备 base-devel、git、cmake、ninja、python、extra-cmake-modules、kdoctools、plasma-wayland-protocols、wayland-protocols、vulkan-headers、xorg-xwayland、qt6-wayland、kpipewire、dbus、curl 和桌面字体。完整示例见 [CI 环境](archlinux/ci.sh)。

```bash
./scripts/build.sh --prepare-only  # 仅检查来源和补丁兼容性
JOBS=6 ./scripts/build.sh          # 编译、测试、打包和复测
./scripts/install.sh --dry-run     # 核对版本、校验值及回退包
./scripts/install.sh               # 终端内确认 pacman 事务
```

也可直接执行 `./scripts/install.sh`，缺少构建清单时会自动构建。除 pacman 安装或回退外，所有步骤均以普通用户运行。构建目录为 `build/<官方版本>/`，发布文件和回退包为 `dist/<官方版本>/`。请保留后者。重跑测试使用 `./scripts/test.sh`。

如果只需要下载，可以单独运行 `./scripts/download.sh`，它不会安装软件。其他发行版可参考 [补丁](patches/deferred-dnd-raise.patch) 并按对应的发行版配方自行编译。

## 更新提醒与回退

```bash
./scripts/reminder.sh enable       # 登录后每 15 分钟检查一次
./scripts/reminder.sh disable      # 关闭并移除用户级定时器
./scripts/rollback.sh --dry-run
./scripts/rollback.sh
```

提醒需要 systemd 用户会话及 libnotify。移动或删除仓库前先关闭提醒。主动回退后若不再想用补丁，也请关闭提醒。已更新到其他版本时请勿降级整个桌面的单个组件。回退脚本只允许与当前官方包匹配的版本。

## English

An independent KWin patch for drag and drop on Arch Linux. A drag can start from a partially covered window without hiding the drop target. Normal clicks still raise on release. See [the English guide](README.en.md).

本项目使用 [GPL-2.0-or-later](LICENSE)。详见[源码与许可](NOTICE.md)。

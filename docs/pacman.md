# kwin-dnd 签名软件源

[软件源首页](https://asikeida.github.io/kwin-patches-public/) · [公开构建记录](https://github.com/asikeida/kwin-patches-public/actions/workflows/arch.yml) · [源码与测试](https://github.com/asikeida/kwin-patches-public/releases)

软件包 `kwin-deferred-raise-bin` 面向 Arch Linux x86_64、Plasma Wayland，会在同一次事务中替换整个 kwin 包。它提供对应版本的 kwin，保留原有运行依赖。仓库版本跟随已测试的 Release，例如 `6.8.4-3.1` 对应官方 `6.8.4-3`。仅使用一种安装渠道。不要向其他发行版或不匹配的 Plasma 版本强装旧包。

## 1. 核对信任范围与指纹

这是第三方软件源。软件包、数据库和文件索引均要求签名。pacman 信任的密钥可对全局软件包签名，信任范围不限于此仓库。请先从独立可信渠道核对主密钥指纹，信任维护者及其构建环境后再继续。

```text
8F7F CF1B AA65 4560 E75B  7FF2 B8F2 2E3E E2D9 0CCA
```

以下命令下载公钥、校验已固定的公钥文件和指纹，核对成功后才导入系统密钥环并进行本地签署。仅在首次配置时执行。若校验失败，请停止并检查密钥轮换公告。

```bash
(
  set -euo pipefail
  dir=$(mktemp -d)
  trap 'rm -rf -- "$dir"' EXIT
  cd "$dir"
  fpr=8F7FCF1BAA654560E75B7FF2B8F22E3EE2D90CCA
  curl --proto '=https' -fsS https://asikeida.github.io/kwin-patches-public/repo-key.asc -o repo-key.asc
  echo 'f84b05f877e592cfb578eb3cedf13a16130b9eb3f860a656e5437a113ebfacbe  repo-key.asc' | sha256sum -c -
  test "$(gpg --homedir "$dir" --batch --show-keys --with-colons repo-key.asc | awk -F: '$1=="fpr" && !seen++ {print $10}')" = "$fpr"
  sudo pacman-key --add repo-key.asc
  sudo pacman-key --lsign-key "$fpr"
)
```

## 2. 启用与安装

用 `sudoedit /etc/pacman.conf` 在所有官方仓库之后追加以下三行。保留字面量 `$arch`，不要重复添加。

```ini
[kwin-dnd]
SigLevel = Required TrustedOnly
Server = https://asikeida.github.io/kwin-patches-public/repo/$arch
```

首次安装前保存工作。用以下命令同步并完整升级。核对目标 KWin 版本，确认只会用新包替换 kwin。如果提示移除其他桌面组件，或官方 KWin 已更新而本仓库仍为旧版本，请取消并等候匹配版本，或移除配置并继续使用官方包。

```bash
sudo pacman -Syu kwin-dnd/kwin-deferred-raise-bin
```

安装后注销再登录。后续执行 `sudo pacman -Syu` 即可获取软件源中新发布的版本。系统不会在后台无人确认地替换 KWin。用 `pacman -Si kwin-dnd/kwin-deferred-raise-bin` 查看同步数据库的信息，`pacman -Q kwin-deferred-raise-bin` 查看已安装版本。原来使用 ./install.sh 的用户也需要执行一次上面的切换命令。

## 3. 停用与回退

从 /etc/pacman.conf 删除刚才的三行。保存工作，执行下列命令，在同一事务中恢复官方包。成功后注销再登录。

```bash
sudo pacman -Syu extra/kwin
```

不再使用本仓库时，可移除本项目的信任密钥。

```bash
sudo pacman-key --delete 8F7FCF1BAA654560E75B7FF2B8F22E3EE2D90CCA
```

## 维护者说明

每日工作流先检查 Arch 官方版本。新版本经过编译、集成测试、解包复测和安装预演后发布到 Release，再由独立任务比对包内容、创建数据库并签名。签名任务使用 main 分支限定的 pacman-signing 环境，Pages 部署单独运行。部署后从公网下载并验签。已发布版本只需修复软件源时，手动运行 Arch KWin，勾选 sync_only 即可。此选项优先于 publish，要求当前官方版本的 Release 已存在。普通推送和 PR 不会触发签名。保留检查和部署失败通知。

主密钥需在构建环境之外安全备份。签名子密钥于 2028-12-27 到期。每日检查会在到期前 30 天提示轮换，届时需要生成新的签名子密钥，更新环境 Secret、仓库公钥、指纹核对说明和文件校验值，并通知使用者刷新公钥。请保护 main 的写入权限。若密钥泄露，立即停止签名，撤销并通知用户移除对应信任。签名校验失败时不要放宽 SigLevel。

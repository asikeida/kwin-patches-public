# 许可与来源

Copyright © 2026 asikeida

本项目的原创补丁、脚本、测试和文档以 GNU 通用公共许可证第 2 版或任何后续版本（GPL-2.0-or-later）发布。详见 [LICENSE](LICENSE)。第三方内容保留上游的版权和许可。

The original patches, scripts, tests and documentation are distributed under the GNU General Public License, version 2 or any later version, without warranty. Third-party works retain their respective copyright notices and licenses.

## KWin 源码与许可

本项目为独立维护的非官方补丁，涉及 [KDE KWin](https://invent.kde.org/plasma/kwin) 的窗口输入、叠放逻辑和集成测试。主要改动在拖放开始后取消源窗口待执行的提升操作，并为点击、拖放和取消添加测试。

当前补丁所修改的 KWin 文件采用 [GPL-2.0-or-later](LICENSE)。上游文件的版权声明及许可标识保留在对应源码中。发布包中其他组件适用各自的许可。请在同版本 Release 下载对应的 `*-source.tar.gz` 和补丁，并从对应标签获取构建脚本，源码包内包含上游的 `src/LICENSES/` 与 Arch 的 PKGBUILD。构建和重新打包流程见 [维护文档](docs/maintenance.md) 与 [打包脚本](archlinux/package.sh)。

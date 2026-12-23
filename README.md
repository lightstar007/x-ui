# x-ui 0.3.2（锁定版本）

vaxilu/x-ui **0.3.2**（2021-08 发布，内置 Xray 1.4.2）的存档和一键安装。

官方仓库在 2026-12-18 改成了 1.0.x 重写版，官方的一键安装和面板菜单里的「更新」现在都会装上新版。
本仓库只装 0.3.2，不从官方拉任何东西。

## 一键安装

```
bash <(curl -Ls https://raw.githubusercontent.com/lightstar007/x-ui/main/install.sh)
```

和原来官方的一样：装完会提示修改账户名、密码和面板端口。

免交互（直接指定账户、密码、端口）：

```
bash <(curl -Ls https://raw.githubusercontent.com/lightstar007/x-ui/main/install.sh) -u 用户名 -p 密码 -P 面板端口
```

只支持 amd64 和 arm64（官方 0.3.2 只发布了这两种）。

## 安装时会做什么

- 先下载安装包和管理脚本，并按 SHA-256 校验安装包，校验不过就停止，不动机器。
- 把原有的 `/usr/local/x-ui`、`/etc/x-ui`、`/usr/bin/x-ui`、`x-ui.service` 整体备份到 `/root/x-ui-backup-<时间>/`。
- 原来是 **0.3.x**：保留数据库（账户、端口、入站、流量），不再提示修改。
- 原来是 **1.0.x 或其他版本**：数据库格式不兼容，移走（备份里有），0.3.2 用全新数据库，然后提示修改账户、密码、端口。
- `/etc/systemd/system/x-ui.service.d/` 下的 drop-in 不动。

装完后，`x-ui` 菜单里的「安装 / 更新 / 更新脚本」都指向本仓库，按「更新」只会重装 0.3.2，数据保留。

## 仓库内容

| 路径 | 说明 |
|---|---|
| `install.sh` | 一键安装脚本（以官方 2022-04 版为底，锁定 0.3.2，从本仓库下载） |
| `x-ui.sh` | 管理菜单，装到 `/usr/bin/x-ui`（官方 2022-04 版，只把下载地址改成本仓库） |
| `release/x-ui-linux-amd64.tar.gz`<br>`release/x-ui-linux-arm64.tar.gz` | 官方 0.3.2 release 原包，未改动，哈希见 `release/SHA256SUMS` |
| 其余源码 | 官方 1.0 重写之前 main 分支的最后一版（2022-04-28，`9c1be8c`），保留完整提交历史 |
| tag `0.3.2` | 0.3.2 安装包对应的源码 |
| `README.upstream.md` | 官方原 README 存档 |

注意：main 分支的 Go 源码比 0.3.2 安装包多了 2021-08 到 2022-04 之间的改动（TG 机器人等），这些改动官方没有正式发布过。
安装用的是 0.3.2 原包，要从源码重新编译出完全相同的程序，请用 tag `0.3.2`。

## 来源与许可

原作者 [vaxilu/x-ui](https://github.com/vaxilu/x-ui)，GPL-3.0，见 [LICENSE](LICENSE)。

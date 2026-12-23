# library/mariadb

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/MariaDB/server（release，tag 形如 mariadb-X.Y.Z） |
| 构建定义来源 | container-ci `library/mariadb/resources/`（Dockerfile.template + 辅助脚本，2026-12-23 迁移基线） |
| loong64 二进制 | https://github.com/loongarch64-releases/mariadb（mariadb_deb.tar.gz）；gosu 取 Loongson-Cloud-Community/gosu |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| Dockerfile.template | template/Dockerfile-debian.template | 拆分（`__MARIADB_VER__`→`{VERSION}`） |
| docker-entrypoint.sh / healthcheck.sh | template/ 同名文件 | 拷贝（entrypoint 同样含版本占位符，apply 同源注入） |

## 改动清单
- 基础镜像: 保持 `debian:unstable-slim`（**显式例外**，同 prometheus-operator：sid 含 loong64；
  兜底：改 `debian:forky-slim` 需验证 deb 包依赖）
- 标签补 `{minor_version}`/`{major_version}` 短别名；「可构建」判据 = loong64 deb 资产存在
## 上游同步清单
1. MariaDB/server 发新版后 get_versions.sh 自动报出；deb 打包布局变化时 update.sh 显式失败
## LoongArch64 约束
- MariaDB 以 loong64 deb 包安装（上游不提供 loong64 源码构建定义）；gosu 用 LoongSon 构建
## 已知问题
- `debian:unstable-slim` 依赖 lcr 的 `library/debian:unstable` 遗留 tag（同 prometheus-operator 的说明）

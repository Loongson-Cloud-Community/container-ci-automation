# library/zookeeper

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/apache/zookeeper（git tag `release-X.Y.Z`） |
| 构建定义来源 | container-ci `library/zookeeper/resources/`（Dockerfile.template + docker-entrypoint.sh，2026-12-23 迁移基线） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| Dockerfile.template | template/Dockerfile-debian.template | 拆分（`ZOOKEEPER_VER`→`{VERSION}`，openjdk→eclipse-temurin） |
| docker-entrypoint.sh | template/ 同名文件 | 1:1 拷贝 |

## 改动清单
- 基础镜像: `openjdk:17` → `eclipse-temurin:{JAVA_VERSION}`（**本地无 openjdk 项目**，
  container-ci 时期 library/openjdk 已停用；改用本地 maintained 的 library/eclipse-temurin，
  JAVA_HOME 同为 /opt/java/openjdk；值集中 update.sh）
- 标签补 `{minor_version}`/`{major_version}` 短别名；「可构建」判据 = Apache 发行包（dlcdn/archive）存在
## 上游同步清单
1. apache/zookeeper 发新 tag 后 get_versions.sh 自动报出（tag 形如 release-X.Y.Z）
## LoongArch64 约束
- 基础镜像 library/eclipse-temurin 为 LoongArch 源码构建
## 已知问题
- 无未解决问题

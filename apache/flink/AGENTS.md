# apache/flink

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/apache/flink（git tag `release-X.Y.Z`） |
| 模板基线 | container-ci `apache/flink/resources/Dockerfile.template`（自有模板） |
| 发行包 | https://github.com/loongarch64-releases/flink（flink-X.Y.Z-bin-scala_2.12.tgz） |
| entrypoint | apache/flink-docker master/{X.Y}/scala_2.12-java17-ubuntu/docker-entrypoint.sh（1:1） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| container-ci Dockerfile.template | template/Dockerfile-debian.template | **提取公共模板**（{FLINK_VER} + 版本条件块占位） |
| flink-docker entrypoint | dockerfiles/{version}/debian/ | update.sh 按版本线目录下载（1:1） |

## 改动清单
- 基础镜像 `lcr…/library/openjdk:17-slim` → `eclipse-temurin:17`（zookeeper/nacos 先例）
- 版本条件块（container-ci dockerfile-maker 语义，update.sh 生成）：
  `<2.2` 注入 gosu 安装块（gosu 1.19 走 loongarch64-releases）；`>=2.2` 注入 `USER flink`
- 发行包判据 = loongarch64-releases/flink 资产存在

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {FLINK_VER} | update.sh | Flink 版本 |
| {AFTER_TGZ_BLOCK} / {BEFORE_ENTRYPOINT_BLOCK} | update.sh | 版本条件块（awk 注入，可为空） |

## 上游同步清单
1. apache/flink 发新 tag 后自动报出（窗口=最近 3 条版本线）；loong64 发行包到位后才可构建
2. flink-docker 版本线目录（scala_2.12-java17-ubuntu）变化时 update.sh 判据报错
## LoongArch64 约束
- 发行包走 loongarch64-releases（上游无 loong64 官方构建）
## 已知问题
- **loongarch64-releases/flink 资产已被清空**（0 releases）：get_versions 输出空、CI 待资产恢复
  （emqx 同款情形）；资产恢复后自动恢复构建

# library/neo4j

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/neo4j/neo4j（git tag X.Y.Z） |
| 模板基线 | container-ci `library/neo4j/resources/Dockerfile.template`（自有模板，__X__ → {X} 化） |
| 社区版 tarball | https://github.com/loongarch64-releases/neo4j（SNAPSHOT-unix tarball） |
| 辅助脚本 | neo4j/docker-neo4j 的 docker-image-src/{分支}/coredb + common（1:1） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| container-ci Dockerfile.template | template/Dockerfile-community.template | **提取公共模板**（占位符化 + lcr 前缀去除） |
| docker-neo4j coredb 脚本 | dockerfiles/{version}/community/local-package/ | update.sh 按分支目录拷贝（1:1） |

## 改动清单
- `FROM lcr…/library/debian:forky` → `debian:{DEBIAN_VERSION}`（无 registry 前缀）
- `COPY --from=lcr…/library/openjdk:{N}` → `COPY --from=eclipse-temurin:{JDK_VER}`（zookeeper 先例）
- JDK 映射：大版本 5 → jdk21；4.x 需 jdk11（本地无 11 线，不迁移，同 tomcat jdk11 决策）；
  新大版本出现时在 update.sh 映射表补行
- 社区版单变体（enterprise 不在迁移范围）

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {JDK_VER} / {DEBIAN_VERSION} | update.sh | JDK 线 / debian 版本 |
| {NEO4J_TARBALL} / {NEO4J_EDITION} / {NEO4J_URI} | update.sh | 社区版 tarball 元数据（loongarch64-releases） |

## 上游同步清单
1. neo4j/neo4j 发新 tag 后自动报出（仅 JDK 映射支持的大版本，当前 5.x）
2. docker-neo4j 的 docker-image-src 分支布局变化时 update.sh 判据报错
## LoongArch64 约束
- 运行 tarball 走 loongarch64-releases（上游无 loong64 官方构建）；su-exec 源码构建（上游模板自带）
## 已知问题
- 无未解决问题

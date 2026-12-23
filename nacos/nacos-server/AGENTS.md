# nacos/nacos-server

## 上游信息
| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/nacos-group/nacos-docker（tag = 版本号；tag 即构建上下文） |
| 构建定义来源 | container-ci `nacos/nacos-server/resources/Dockerfile.template`（2026-12-23 迁移基线） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| 上游仓库 tag checkout | dockerfiles/{version}/default/ | update.sh 克隆（构建上下文，含 bin/ conf/ 等） |
| Dockerfile.template | template/Dockerfile-default.template | 拆分（`__NACOS_VERSION__`→`{VERSION}`，openjdk→eclipse-temurin） |
| 上游 build/Dockerfile | 同上下文 | 被本地模板覆盖（上游定义不面向 loong64） |

## 改动清单
- 基础镜像: `openjdk:17` → `eclipse-temurin:{JAVA_VERSION}`（同 library/zookeeper 的理由）
- 构建 Dockerfile 落位上下文根（build.py 约定）+ 保留 `build/Dockerfile` 副本（ADD 路径与上游一致）
- 标签补 `{minor_version}`/`{major_version}` 短别名
## 上游同步清单
1. nacos-group/nacos-docker 发新 tag 后 get_versions.sh 自动报出；上游构建上下文结构变化时 update.sh 显式失败
## LoongArch64 约束
- 模板内含 loong64 工具链下载（loong64/uv release）
## 已知问题
- 无未解决问题

# library/logstash

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/elastic/logstash（release） |
| 构建定义来源 | container-ci `library/logstash/resources/`（Dockerfile.template.1/.2 + update.sh，2026-12-23 迁移基线） |
| env2yaml 来源 | https://github.com/elastic/dockerfiles（v{version} tag）或 elastic/logstash 源码树 |
| loong64 发行包 | https://github.com/loongarch64-releases/logstash |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| Dockerfile.template.1（env2yaml go） | template/Dockerfile-env2yaml-go.template | 拆分（`{{ version }}`→`{VERSION}`） |
| Dockerfile.template.2（env2yaml java） | template/Dockerfile-env2yaml-java.template | 拆分（同上） |
| resources/update.sh + prepare()（env2yaml 分支选择） | template/update.sh | 重写（直下模式：按 env2yaml 实现选模板与上下文） |

## 改动清单
- env2yaml 双实现分支**保留**（忠实迁移）：elastic/dockerfiles 有 env2yaml/lib → java 模板；
  否则取 elastic/logstash 源码 docker/data/logstash → go 模板
- 基础镜像: `debian:14-slim` → `debian:forky-slim`（约束 2/7；值集中 update.sh）
- 标签补 `{minor_version}`/`{major_version}` 短别名；「可构建」判据 = loong64 发行包存在
## 上游同步清单
1. elastic/logstash 发新版后 get_versions.sh 自动报出；两个上游 v{version} tag 都缺失时 update.sh 显式失败
## LoongArch64 约束
- 发行包来自 loongarch64-releases 的 loong64 构建；env2yaml go 模板含 loong64 构建路径
## 已知问题
- 无未解决问题

# grafana/pyroscope

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/grafana/pyroscope（release） |
| 构建定义来源 | container-ci `grafana/pyroscope/resources/Dockerfile.template`（2026-12-23 迁移基线） |
| loong64 二进制 | https://github.com/loongarch64-releases/pyroscope（pyroscope / profilecli 单文件资产） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| Dockerfile.template | template/Dockerfile-distroless.template | 拆分（FROM 基础镜像改占位符） |
| prepare()（wget 二进制 + 默认配置） | template/update.sh | 重写（直下模式，apply-templates.sh 空操作） |
| cmd/pyroscope/pyroscope.yaml | dockerfiles/…/pyroscope.yaml | update.sh 按 tag 从上游 raw 下载（1:1） |

## 改动清单
- 基础镜像: builder `debian:forky-slim`（值集中 update.sh）；运行基座 `distroless/static-debian12:latest`
  → `{DISTROLESS_REF}`（去 registry 前缀，约束 2）；标签补 `{minor_version}`/`{major_version}` 短别名
- Dockerfile 本身无版本字符串（二进制 COPY 进上下文），版本只存在于上下文文件名与 tag

## 上游同步清单
1. loongarch64-releases/pyroscope 发新版后 get_versions.sh 自动报出；默认配置跟随上游 tag
## LoongArch64 约束
- 二进制来自 loongarch64-releases；运行基座为 LoongSon 维护的 distroless
## 已知问题
- 无未解决问题（渲染/上下文组装逻辑与 container-ci 旧流水线一致）

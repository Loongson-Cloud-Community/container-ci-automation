# emqx/emqx

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/emqx/emqx（release） |
| 构建定义来源 | container-ci `emqx/emqx/resources/`（Dockerfile.template + dockerfile-maker.sh，2026-12-23 迁移基线） |
| loong64 二进制 | https://github.com/loongarch64-releases/emqx（发行包 + .sha256） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| Dockerfile.template | template/Dockerfile-debian.template | 拆分（ARG/ENV 值改占位符 `{PKG_*}`/`{VERSION}`/`{SHA256_LOONG64}`） |
| dockerfile-maker.sh（命名/校验和逻辑） | template/update.sh + template/emqx_lib.sh | 重写（emqx_lib.sh 为唯一判据，见下） |
| docker-entrypoint.sh | template/ 同名文件 | 1:1 拷贝 |

## 改动清单
- **命名判据唯一化**: 开源/企业命名分叉（>=5.9 → emqx-enterprise）写在 `template/emqx_lib.sh`，
  get_versions.sh 与 update.sh 共用（沿用 library/eclipse-temurin 的 version_lib.sh 先例，
  避免「发现版本/取元数据判据不同源」，见 docs/02 2026-11-05）
- 占位符命名 `{PKG_TAG}`/`{PKG_NAME}`/`{PKG_ID}`/`{PKG_VERSION_ID}`——避开模板内
  `${RAW_VERSION}`/`${EMQX_NAME}`/`${ID}` 等 shell 引用（cadvisor 同类问题，见 docs/02）
- 基础镜像: `debian:14-slim` → `debian:forky-slim`（去 registry 前缀，约束 2；值集中 update.sh）
## 上游同步清单
1. emqx/emqx 发新版后 get_versions.sh 自动报出（且要求 loong64 资产已同步）
## LoongArch64 约束
- 二进制来自 loongarch64-releases；5.9 前后发行包命名不同（emqx_lib.sh 判据）
## 已知问题
- **loongarch64-releases/emqx 资产已下架**（仓库仅剩 README）：当前 get_versions 因此不报版本
  （CI 保持绿色），待 loong64 发布链恢复后自动恢复构建；container-ci 旧流水线近期的 success
  同样是「无新版本」空转，非真实构建

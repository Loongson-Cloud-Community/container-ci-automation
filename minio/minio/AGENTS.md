# minio/minio

## 上游信息
| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/minio/minio（tag 形如 RELEASE.*；源码构建） |
| 构建定义来源 | container-ci `minio/minio/resources/Dockerfile.template`（2026-12-23 迁移基线） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| Dockerfile.template | template/Dockerfile-debian.template | 拆分（`{{ minio_version }}`→`{VERSION}`、`{{ mc_version }}`→`{MC_VERSION}`） |
| resources/update.sh（探测 mc 版本 + awk 渲染） | template/update.sh + apply-templates.sh | 重写（bash + sed；mc 版本探测改 git ls-remote，不走 GitHub API） |

## 改动清单
- 基础镜像: builder `golang:1.24-trixie` → `golang:1.24`；final `debian:trixie-slim` → `debian:forky-slim`
  （约束 2/7；值集中 update.sh）
- 构建期工具 mc 的版本动态探测（minio/mc 最新 RELEASE tag，与 container-ci 判据一致）
- 标签: latest / {version} / {version}-cpuv1（RELEASE.* 非语义格式，三个版本变量同值）
## 上游同步清单
1. minio/minio 发新 RELEASE tag 后 get_versions.sh 自动报出
## LoongArch64 约束
- 多阶段源码构建（golang 在 loong64 原生编译）
## 已知问题
- 无未解决问题

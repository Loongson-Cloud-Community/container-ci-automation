# minio/mc

## 上游信息
| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/minio/mc（tag 形如 RELEASE.YYYY-MM-DDTHH-MM-SSZ；源码构建） |
| 构建定义来源 | container-ci `minio/mc/resources/Dockerfile.template`（2026-12-23 迁移基线） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| Dockerfile.template | template/Dockerfile-scratch.template | 拆分（`{{ mc_version }}`→`{VERSION}`） |
| resources/update.sh（awk 渲染） | template/update.sh + apply-templates.sh | 重写（bash + sed） |

## 改动清单
- 基础镜像: builder `golang:1.24-trixie` → `golang:1.24`（本地 library/golang tag 形态，约束 2/6）；
  `golang:1.22-alpine` 保持（本地有 `{minor_version}-alpine` tag）；final 为 scratch 不动
- 标签: latest / {version} / {version}-cpuv1（**版本为 RELEASE.* 非语义格式**，三个版本变量同值，
  见 docs/01 版本变量规则）；「可构建」判据 = minio/mc tag 存在
## 上游同步清单
1. minio/mc 发新 RELEASE tag 后 get_versions.sh 自动报出（历史 tag 由 processed_versions 去重）
## LoongArch64 约束
- 多阶段源码构建（golang 在 loong64 原生编译），final scratch 仅含静态二进制
## 已知问题
- 无未解决问题

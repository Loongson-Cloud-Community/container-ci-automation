# helm/helm

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/helm/helm（release） |
| 模板基线 | alpine-docker/helm master 的 Dockerfile（2026-12-23 提取为公共模板） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| alpine-docker/helm Dockerfile | template/Dockerfile-alpine.template | **提取公共模板**（loongarch64 case 与版本占位符固化） |
| container-ci dockerfile-maker.sh | template/update.sh + apply-templates.sh | 重写（纯模板渲染，无克隆） |

## 改动清单
- 架构 case 增加 `loongarch64) ARCH=loong64`（固化进模板）；`ARG VERSION` 值改 `{VERSION}` 注入
- 基础镜像 `alpine:latest` → `alpine:{ALPINE_VERSION}`（对齐仓库统一版本 3.24，集中管理）
- 「可构建」判据 = get.helm.sh 的 loong64 发行包存在

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} / {ALPINE_VERSION} | update.sh | Helm 版本 / 基础镜像版本 |

## 上游同步清单
1. helm/helm 发新版后 get_versions.sh 自动报出；BASE_URL/下载布局变化时 update.sh 判据报错
## LoongArch64 约束
- 发行包使用 get.helm.sh 的 linux-loong64 构建
## 已知问题
- 无未解决问题

# openresty/openresty

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/openresty/docker-openresty（git tag `X.Y.Z.W[-N]`） |
| 模板基线 | 上游 alpine/Dockerfile、alpine/Dockerfile.fat（2026-12-24 提取为公共模板） |
| 源码包 | https://github.com/loongarch64-sources/openresty（重打包源码，含 loong64 修复） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| alpine/Dockerfile | template/Dockerfile-alpine.template | **提取公共模板**（RESTY_* ARG 值→占位符 + 源码 URL 补丁固化） |
| alpine/Dockerfile.fat | template/Dockerfile-fat.template | 提取公共模板（fat 基座改本项目互引） |
| nginx.conf / nginx.vh.default.conf | dockerfiles/{version}/{variant}/ | update.sh 从上游 tag 拷贝（1:1） |

## 改动清单
- 源码下载改 `loongarch64-sources/openresty` 重打包（官方源无 loong64 修复，container-ci 同款）
- alpine 基础镜像统一 3.24（覆盖上游 pin，同 library/haproxy 先例）
- fat 变体 `RESTY_FAT_IMAGE_BASE/TAG` → `openresty/openresty:{VERSION}-alpine`（变体互引，
  构建顺序=config.yml 变体顺序，同 library/nginx）
- 历史分支补丁不迁移：<=1.25 的 PCRE/config.guess 补丁（仅最新线构建，不触发）
- 版本轴 = 四段版本 X.Y.Z.W（{minor_version} 无语义，标签仅 {version} 族）

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} / {ALPINE_VERSION} | update.sh | OpenResty 版本 / alpine 版本 |
| {OPENSSL_VERSION} / {OPENSSL_PATCH_VERSION} / {PCRE_VERSION} / {PCRE_SHA256} | update.sh | 上游 ARG 值（每版本提取） |

## 上游同步清单
1. 上游发新 tag 后自动报出（判据=loongarch64-sources 资产存在，同 emqx 先例）
2. RESTY_* ARG 改名时 update.sh 解析报错
## LoongArch64 约束
- 源码必须用 loongarch64-sources 重打包版（官方源缺 config.guess 等 loong64 支持）
## 已知问题
- loongarch64-sources/openresty 资产滞后（最新 1.29.2.3，上游已 1.31.x）：
  get_versions 仅报出有资产的最新版，资产跟进后自动构建

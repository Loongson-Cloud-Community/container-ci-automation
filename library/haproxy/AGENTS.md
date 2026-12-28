# library/haproxy

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/docker-library/haproxy |
| 分支 | master |
| 上次同步 commit | `f19525673600`（2026-12-23，迁移基线；update.sh 构建时浅克隆最新 HEAD） |
| 上游渲染方式 | jq-template（`Dockerfile.template` + `versions.sh` 从 haproxy.org 抓版本/校验和 → `versions.json`，`apply-templates.sh` 生成 `{X.Y}/Dockerfile` 与 `{X.Y}/alpine/Dockerfile`，生成物入库） |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| {X.Y}/Dockerfile | dockerfiles/{version}/debian/Dockerfile | 上游直下（update.sh 下载 + sed 基础镜像，erlang 模式） |
| {X.Y}/alpine/Dockerfile | dockerfiles/{version}/alpine/Dockerfile | 上游直下（同上） |
| {X.Y}/{,alpine/}docker-entrypoint.sh | dockerfiles/{version}/{variant}/ 同名文件 | 1:1 拷贝 |
| versions.sh / update.sh / Dockerfile.template / apply-templates.sh | — | 上游渲染链，本地不映射（直接消费生成物） |
| versions.json | — | 上游生成物，get_versions.sh 只读取其 version 字段 |
| generate-stackbrew-library.sh / README / LICENSE | — | 上游官方镜像库元数据与文档，不映射 |
| — | get_versions.sh | 本地新增（读上游 versions.json，过滤 dev/rc 版本） |
| — | config.yml | 本地新增 |

## 改动清单

- 基础镜像: debian `trixie-slim` → `forky-slim`（Debian 统一 forky 为 loong64 平台硬约束）；
  alpine `3.25` → `3.24`（对齐仓库统一版本）；值集中在 template/update.sh，sed 自动适配上游 suite 变化
- FROM 不带 registry 前缀（约束 2）
- 模式: erlang 模式（上游提交成品 Dockerfile，apply-templates.sh 空操作）；
  update.sh 校验 `ENV HAPROXY_VERSION`，版本不符时显式报错
- 构建依赖: update.sh 对 debian 变体在 `libc6-dev` 行后注入 `libcrypt-dev`（含显式校验）——
  haproxy 默认 USE_LIBCRYPT/USE_CRYPT_H 需要 crypt.h 与 -lcrypt，Debian 上由 libcrypt-dev 提供
  （libc6-dev 不含，forky/sid 起缺失会导致 src/cfgparse.c 编译失败）；上游自带时跳过注入

## 变量表

| 变量 | 来源 | 说明 |
|------|------|------|
| debian_version / alpine_version | update.sh | 基础镜像版本（forky / 3.24） |

## 上游同步清单

1. 上游新增/淘汰版本线（目录）时 get_versions.sh 自动跟随 versions.json，无需改动；
   3.6 等 dev 线由 get_versions.sh 的 `X.Y.Z` 正则过滤，正式发布后自动纳入
2. 上游若改变版本线目录命名或 ENV 字段名，update.sh 校验会显式报错，届时同步改解析逻辑

## LoongArch64 约束

- Debian 基础镜像固定 forky（全局硬约束），不随上游 trixie 变化

## 已知问题

- 无未解决问题（生成的 Dockerfile 与 container-ci 旧流水线产物的差异仅为上游演进
  （socat 依赖、apt-get dist-clean 等）与 FROM 基础镜像按本仓库约束不同；
  container-ci 仓库内提交的产物副本滞后上游，本地以构建时上游 HEAD 为准）

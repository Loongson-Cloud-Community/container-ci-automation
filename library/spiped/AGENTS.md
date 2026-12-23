# library/spiped

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/TimWolla/docker-spiped |
| 分支 | master |
| 上次同步 commit | `2d28b580095f`（2026-12-23，迁移基线；update.sh 构建时浅克隆最新 HEAD） |
| 上游渲染方式 | 每版本线目录提交成品 Dockerfile（`{X.Y}/Dockerfile` + `{X.Y}/alpine/Dockerfile`），无模板 |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| {X.Y}/Dockerfile | dockerfiles/{version}/debian/Dockerfile | 上游直下（update.sh 下载 + sed 基础镜像，erlang 模式） |
| {X.Y}/alpine/Dockerfile | dockerfiles/{version}/alpine/Dockerfile | 上游直下（同上） |
| {X.Y}/{docker-entrypoint.sh,spiped-generate-key.sh} | dockerfiles/{version}/{variant}/ 同名文件 | 1:1 拷贝 |
| — | get_versions.sh | 本地新增（解析各版本线 Dockerfile 的 ENV SPIPED_VERSION） |
| — | config.yml | 本地新增 |

## 改动清单

- 基础镜像: debian `trixie-slim` → `forky-slim`（Debian 统一 forky 为 loong64 平台硬约束）；
  alpine 对齐仓库统一版本 `3.24`（当前上游 1.6 线恰为 3.24，版本值集中在 template/update.sh，上游变化时 sed 自动适配）
- FROM 不带 registry 前缀（约束 2），构建基础镜像由 CI 侧 buildkitd mirror 解析
- 模式: erlang 模式（上游提交成品 Dockerfile，update.sh 直下 + sed，apply-templates.sh 空操作）

## 变量表

| 变量 | 来源 | 说明 |
|------|------|------|
| debian_version / alpine_version | update.sh | 基础镜像版本（forky / 3.24） |

## 上游同步清单

1. 上游若新增版本线目录（如 `1.7/`），get_versions.sh 自动发现，无需改动
2. 上游若改变版本线目录命名（不再用 `{X.Y}/`）或 Dockerfile 内版本字段，get_versions.sh / update.sh 的解析会显式报错，届时按新结构改解析逻辑

## LoongArch64 约束

- Debian 基础镜像固定 forky（全局硬约束），不随上游 trixie 变化

## 已知问题

- 无未解决问题（生成的 Dockerfile 已与 container-ci 旧流水线产物逐行比对，仅 FROM 基础镜像按本仓库约束不同）

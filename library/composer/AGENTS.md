# library/composer

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/composer/docker |
| 分支 | main |
| 上次同步 commit | `285fa6561ab4`（2026-12-23，迁移基线；update.sh 构建时浅克隆最新 HEAD） |
| 上游渲染方式 | 每版本线目录提交成品 Dockerfile（`{X.Y}/`、`latest/`），基础镜像 pin `php:{X}-alpine` |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| */Dockerfile（pin 目标版本的目录） | dockerfiles/{version}/alpine/Dockerfile | 上游直下（update.sh 下载，erlang 模式） |
| */docker-entrypoint.sh | dockerfiles/{version}/alpine/docker-entrypoint.sh | 1:1 拷贝 |
| — | get_versions.sh | 本地新增（解析各目录 Dockerfile 的 ENV COMPOSER_VERSION） |
| — | config.yml | 本地新增 |

## 改动清单

- 无内容改写：上游 Dockerfile 已 pin `php:8.5-alpine`（与 container-ci 旧流水线的固定值一致），
  FROM 不加 registry 前缀（约束 2）；update.sh 只做 FROM 形态校验
- 版本轴: 上游目录名（1.10 / 2.2 / latest）不作为版本轴，以 ENV COMPOSER_VERSION 为准，
  同一目录换 pin 即产生新版本（get_versions.sh 自动发现）
- 模式: erlang 模式（上游提交成品 Dockerfile，apply-templates.sh 空操作）

## 变量表

| 变量 | 来源 | 说明 |
|------|------|------|
| （无模板变量） | — | 成品 Dockerfile 直下，不渲染 |

## 上游同步清单

1. 上游新增/合并版本线目录时 get_versions.sh 自动发现，无需改动
2. 上游若改变 FROM 形态（如改 `php:{X}-debian`）update.sh 会显式报错，届时同步改校验与 AGENTS.md

## LoongArch64 约束

- 基础镜像 php:8.5-alpine 由 library/php 提供（LoongArch 构建）；不加 registry 前缀，
  CI 侧 buildkitd mirror 解析到 lcr

## 已知问题

- 基础镜像 pin php:8.5-alpine 跟随上游；本地 library/php 当前版本线为 8.2–8.4，
  8.5 线镜像为 container-ci 时期 library/php 已发布 tag。若后续 8.5 线失去维护，
  需与 library/php 协调扩展版本线（或上游改 pin 时自动跟随）

# library/nextcloud

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/nextcloud/docker |
| 分支 | master |
| 上次同步 commit | 2026-12-23 迁移基线（update.sh 构建时浅克隆最新 HEAD） |
| 上游渲染方式 | 按版本线目录提交成品（`{N}/{apache,fpm,fpm-alpine}/Dockerfile` + 辅助文件），版本 pin 在 `ENV NEXTCLOUD_VERSION` |

## 映射表

| 来源 | 本地路径 | 关系 |
|------|----------|------|
| {N}/{apache,fpm,fpm-alpine}/ | dockerfiles/{version}/{variant}/ | 上游直下（update.sh 下载 + sed，erlang 模式） |
| 各目录 config/、cron.sh、entrypoint.sh、upgrade.exclude | 同名文件 1:1 拷贝 |
| Dockerfile-{alpine,debian}.template、.config/、.examples/ | — | 上游渲染链与示例，本地不映射（直接消费生成物） |
| — | get_versions.sh | 本地新增（浅克隆解析各版本线 Dockerfile 的 ENV NEXTCLOUD_VERSION） |
| — | config.yml | 本地新增 |

## 改动清单

- 基础镜像适配本地 library/php tag（集中规则，不逐变体硬编码）：
  - `php:{X}-{apache|fpm}-{suite}` → `php:{X}-{apache|fpm}`（本地 tag 无 suite 后缀）
  - `php:{X}-fpm-alpine{N}` / `php:{X}-fpm{N}`（上游 alpine 口味两种写法）→ `php:{X}-alpine-fpm`
- FROM 不带 registry 前缀（约束 2）；模式为 erlang 模式（apply-templates.sh 空操作）
- 标签: `{version}-{口味}` / `{minor_version}-{口味}` / `{major_version}-{口味}`；
  **多版本线并行（32/33/34/35…）故不设 latest**（避免跨版本线互相覆盖）

## 变量表

| 变量 | 来源 | 说明 |
|------|------|------|
| （无模板变量） | — | 成品 Dockerfile 直下；基础镜像适配为固定 sed 规则 |

## 上游同步清单

1. 上游新版本线目录（如 36/）自动纳入（get_versions.sh 动态发现数字目录）
2. 上游升 PHP pin（如 8.4 → 8.5）自动跟随；需确认本地 library/php 有对应版本线 tag
3. 上游改变 FROM 命名形态时 update.sh 的适配校验会显式报错

## LoongArch64 约束

- 基础镜像 php:{X}-* 由 library/php 提供（LoongArch 构建）

## 已知问题

- 各版本线的 PHP pin 不同（如 33 线 8.4、35 线 8.5）；本地 library/php 当前版本线为 8.2–8.4，
  8.5 线镜像为 container-ci 时期已发布 tag（同 library/composer、yourls 的说明）
- 生成的 Dockerfile 已与 container-ci 旧流水线产物比对：差异为版本线差异（33.0.2 vs 33.0.12）
  与 FROM 适配，无迁移丢失

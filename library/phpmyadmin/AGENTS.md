# library/phpmyadmin

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/phpmyadmin/docker |
| 分支 | master |
| 上次同步 commit | `549fbaa564e6`（2026-12-23，迁移基线；update.sh 构建时浅克隆最新 HEAD） |
| 上游渲染方式 | 仓库自带 `Dockerfile-{debian,alpine}.template` + update.sh 生成 `apache/`、`fpm/`、`fpm-alpine/` 成品目录（生成物入库） |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| apache/、fpm/、fpm-alpine/（成品目录） | dockerfiles/{version}/{variant}/ | 上游直下（update.sh 下载 + sed，erlang 模式） |
| 各目录 docker-entrypoint.sh / config.inc.php / helpers.php | 同名文件 1:1 拷贝 |
| Dockerfile-{debian,alpine}.template、update.sh、Makefile、hooks/、testing/ | — | 上游渲染链与维护/测试文件，本地不映射（直接消费生成物） |
| — | get_versions.sh | 本地新增（phpmyadmin/phpmyadmin 的 tag RELEASE_X_Y_Z → X.Y.Z） |
| — | config.yml | 本地新增 |

## 改动清单

- 基础镜像: apache / fpm 口味保持上游 `php:{X}-apache` / `php:{X}-fpm`（本地 library/php 有对应 tag）；
  **fpm-alpine 口味 FROM 适配本地命名**：上游 `php:{X}-fpm-alpine` → `php:{X}-alpine-fpm`
  （本地 library/php 的 alpine-fpm 变体 tag 形如 `{minor_version}-alpine-fpm`）
- FROM 不带 registry 前缀（约束 2）
- 模式: erlang 模式（上游提交成品目录，apply-templates.sh 空操作）；update.sh 校验
  `ENV VERSION={version}`，上游成品目录版本不符时显式报错

## 变量表

| 变量 | 来源 | 说明 |
|------|------|------|
| （无模板变量） | — | 成品 Dockerfile 直下，不渲染 |

## 上游同步清单

1. 上游升版本（ENV VERSION 变化）后，get_versions.sh 自动报出新版本，无需改动
2. 上游若改变成品目录布局或 ENV 字段名，update.sh 校验会显式报错，届时同步改解析逻辑
3. 上游 PHP 基础镜像升线（如 8.3 → 8.4）时自动跟随；需确认本地 library/php 有对应版本线 tag

## LoongArch64 约束

- 基础镜像 php:{X}-* 由 library/php 提供（LoongArch 构建）
- fpm-alpine 口味命名差异见改动清单（本地 php 变体名为 alpine-fpm）

## 已知问题

- 无未解决问题（生成的 Dockerfile 已与 container-ci 旧流水线产物逐行比对，仅 FROM 基础镜像按本仓库约束不同）

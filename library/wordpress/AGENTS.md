# library/wordpress

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/docker-library/wordpress |
| 分支 | master |
| 上次同步 commit | `d1af2245d896`（2026-12-23，迁移基线；update.sh 构建时浅克隆最新 HEAD） |
| 上游渲染方式 | jq-template（`Dockerfile.template` + `versions.sh` 取 wordpress.org 版本/sha1 → `versions.json`，`apply-templates.sh` 生成 `{series}/php{X.Y}/{apache,fpm,fpm-alpine}/Dockerfile`，生成物入库） |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| latest/php8.3/{apache,fpm,fpm-alpine}/ | dockerfiles/{version}/{variant}/ | 上游直下（update.sh 下载 + sed，erlang 模式） |
| 各目录 docker-entrypoint.sh / wp-config-docker.php | 同名文件 1:1 拷贝 |
| versions.sh / update.sh / Dockerfile.template / apply-templates.sh / cli-entrypoint.sh | — | 上游渲染链与 cli 系列文件，本地不映射 |
| versions.json | — | 上游生成物，get_versions.sh 只读取 `.latest.version` |
| beta/、cli/、latest/php8.2–php8.6 其余 PHP 线 | — | 不迁移（见改动清单） |
| generate-stackbrew-library.sh / README / LICENSE | — | 上游官方镜像库元数据与文档，不映射 |
| — | get_versions.sh | 本地新增（读上游 versions.json 的 latest 系列版本） |
| — | config.yml | 本地新增 |

## 改动清单

- 系列: 上游按 `{latest,beta,cli} × php8.2–8.6 × {apache,fpm,fpm-alpine}` 展开 →
  本地只保留 **latest 系列 × 单 PHP 线（8.3）× 三口味**（单基础镜像版本线为约束 6；
  PHP 线取 container-ci 旧流水线短标签族的规范线 8.3，值集中在 template/update.sh）
- 基础镜像: apache / fpm 口味保持上游 `php:8.3-apache` / `php:8.3-fpm`；
  **fpm-alpine 口味 FROM 适配本地命名**：上游 `php:8.3-fpm-alpine` → `php:8.3-alpine-fpm`
  （本地 library/php 的 alpine-fpm 变体 tag 形如 `{minor_version}-alpine-fpm`，同 phpmyadmin / yourls）
- 标签: 只保留短标签族 `{version}-{口味}` / `{minor_version}-{口味}` / `{major_version}-{口味}` + 口味别名，
  apache 为默认口味另加无后缀标签与 latest；container-ci 的 `php8.x-` 前缀标签族随 PHP 矩阵一并不迁移
- FROM 不带 registry 前缀（约束 2）；模式为 erlang 模式（apply-templates.sh 空操作）

## 变量表

| 变量 | 来源 | 说明 |
|------|------|------|
| series / php_version | update.sh | 系列（latest）与 PHP 版本线（8.3），集中管理 |

## 上游同步清单

1. 上游 WordPress 发新版本：versions.json 更新后 get_versions.sh 自动报出，无需改动
2. 上游淘汰 php8.3 线时 update.sh 显式报错，届时调整 `php_version`（需确认本地 library/php 有对应版本线）
3. 如需迁移 beta / cli 系列：cli 为 wp-cli 独立版本轴，建议单列项目（见已知问题）

## LoongArch64 约束

- 基础镜像 php:8.3-* 由 library/php 提供（LoongArch 构建）

## 已知问题

- **cli 系列（wordpress:cli）未迁移**：wp-cli 版本轴（3.0.x）与 WordPress 版本轴（7.2.x）不同，
  build.py 单版本轴放不下，建议单列 `library/wordpress-cli` 项目后再迁移
- 生成的 Dockerfile 已与 container-ci 旧流水线产物逐行比对：仅 FROM 按本仓库约束不同 +
  fpm-alpine 口味上游新增 `imagemagick-heic`（AVIF 支持，container-ci 副本滞后上游）

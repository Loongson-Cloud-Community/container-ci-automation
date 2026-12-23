# library/yourls

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/YOURLS/containers |
| 分支 | main |
| 上次同步 commit | `e0cc0deaa312`（2026-12-23，迁移基线：`images/yourls/` 下 Dockerfile.template + bin/generate-variants.sh 产物拆分） |
| 上游渲染方式 | 单 `Dockerfile.template`（`%%VARIANT%%`/`%%VARIANT_EXTRAS%%`/`%%VARIANT_FILES%%`/`%%CMD%%` 占位）+ `bin/generate-variants.sh` 生成 apache / fpm / fpm-alpine 三变体 |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| Dockerfile.template + bin/generate-variants.sh | template/Dockerfile-{apache,fpm,fpm-alpine}.template | 拆分（生成器产物固化为每变体一个模板，占位符改 `{VERSION}`/`{SHA256}`/`{PHP_VERSION}`） |
| container-entrypoint.sh、config-container.php | template/ 同名文件 | 1:1 拷贝 |
| files/{ports.conf,vhost.conf,vhost-https.conf} | template/files/ 同名文件 | 1:1 拷贝（仅 apache 变体使用） |
| bin/generate-variants.sh 的 sha256 计算 | template/update.sh | 重写（下载 tarball 本地计算 sha256 → versions.json） |
| — | template/apply-templates.sh | 本地新增（jq 提取 + sed 渲染 3 变体） |
| .php-version、stack.yml、README、LICENSE | — | 上游维护/示例文件，不映射 |

## 改动清单

- 基础镜像: `FROM php:8.5-%%VARIANT%%` → `FROM php:{PHP_VERSION}-apache|fpm|alpine-fpm`；
  **fpm-alpine 口味 FROM 适配本地命名**：上游 `php:{X}-fpm-alpine` → `php:{X}-alpine-fpm`
  （本地 library/php 的 alpine-fpm 变体 tag 形如 `{minor_version}-alpine-fpm`）
- 模板: 上游单模板 + 生成器 → 本地 3 个静态变体模板（skill 拆分原则），变体差异
  （a2enmod / apk add bash / COPY files + EXPOSE / CMD）固化进各自模板，无条件逻辑
- FROM 不带 registry 前缀（约束 2）

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} | update.sh | YOURLS 版本号（get_versions.sh 取上游 YOURLS/YOURLS release） |
| {SHA256} | update.sh | 源码 tarball sha256（本地下载计算，不依赖 GitHub API） |
| {PHP_VERSION} | update.sh | 基础镜像 PHP 版本线（8.5，跟随上游 pin，集中管理） |

## 上游同步清单

1. 上游 Dockerfile.template 改结构 / 改 PHP pin 时：重新跑一遍上游 `bin/generate-variants.sh`
   拆分 3 个模板，同步 `{PHP_VERSION}` 值与 AGENTS.md
2. container-entrypoint.sh / config-container.php / files/ 跟随上游更新（1:1 拷贝）
3. 上游若给 YOURLS/YOURLS 发新 release，config.yml 的 github_releases 版本源自动报出

## LoongArch64 约束

- 基础镜像 php:8.5-* 由 library/php 提供（LoongArch 构建）；不加 registry 前缀，CI 侧 buildkitd mirror 解析到 lcr

## 已知问题

- 基础镜像 PHP 版本线 pin 8.5（跟随上游）；本地 library/php 当前版本线为 8.2–8.4，
  8.5 线镜像为 container-ci 时期已发布 tag，需注意维护同步（同 library/composer）
- 对比说明：container-ci 旧流水线仓库里提交的 entrypoint 副本落后上游
  （上游 2026-08 重构 cookiekey / init.d 逻辑），本项目以上游当前 HEAD 为准

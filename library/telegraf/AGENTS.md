# library/telegraf

## 上游信息

| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/influxdata/telegraf（tag `v{version}`），发行包 dl.influxdata.com |
| 构建定义来源 | container-ci `library/telegraf/resources/`（docker-library 风格 jq-template 工具链，2026-12-23 迁移基线） |
| 上游渲染方式 | jq-template（`{alpine,debian}/Dockerfile.template` + versions.sh → versions.json） |

## 映射表

| 来源 | 本地路径 | 关系 |
|------|----------|------|
| resources/alpine/Dockerfile.template | template/Dockerfile-alpine.template | 拆分（jq-template 表达式改 `{VERSION}`/`{ALPINE_VERSION}`） |
| resources/debian/Dockerfile.template | template/Dockerfile-debian.template | 拆分（同上，`{DEBIAN_VERSION}`） |
| resources/{alpine,debian}/entrypoint.sh | template/entrypoint-{alpine,debian}.sh | 1:1 拷贝（两口味内容不同：sh/bash） |
| resources/versions.sh + update.sh + apply-templates.sh | template/update.sh + template/apply-templates.sh | 重写（bash + sed；发行包存在性校验） |
| — | get_versions.sh | 本地新增（influxdata/telegraf git tag，排除 rc） |

## 改动清单

- 基础镜像: `alpine:3.22` / `debian:trixie`（container-ci）→ `alpine:3.24` / `buildpack-deps:forky-curl`
  （对齐仓库统一版本；debian 口味上游本就是 buildpack-deps 族，仅 suite 改 forky，集中管理）；
  FROM 不带 registry 前缀（约束 2）
- 标签: 保留 container-ci 标签族（debian 为默认：latest / {version}；alpine: alpine / {version}-alpine）
  + `{minor_version}` 短别名；**去掉 `{version}-alpine3.22`、`{version}-trixie` 式含基础镜像版本的标签**
- 可构建判据: update.sh 校验 dl.influxdata.com 发行包存在

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} | update.sh | Telegraf 版本号（ENV TELEGRAF_VERSION） |
| {ALPINE_VERSION} / {DEBIAN_VERSION} | update.sh | 基础镜像版本（3.24 / forky） |

## 上游同步清单

1. influxdata/telegraf 发新版后 get_versions.sh 自动报出
2. 发行包 URL 布局变化时 update.sh 校验会显式报错

## LoongArch64 约束

- 模板 ARCH case 含 `loongarch64 → loong64`（上游 docker-library 风格模板自带多架构 case）

## 已知问题

- 无未解决问题（渲染结果已与 container-ci 旧流水线产物逐行比对，仅 FROM 与生成警告头注释不同）

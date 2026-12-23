# oliver006/redis_exporter

## 上游信息

| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/loongarch64-releases/redis_exporter（release 版本号 = loong64 二进制同源） |
| 构建定义来源 | container-ci `oliver006/redis_exporter/template/templates/`（jinja2 模板，2026-12-23 迁移基线） |
| 上游渲染方式 | jinja2（`{{ redis_exporter_version }}` `{{ alpine_version }}`）+ Makefile |

## 映射表

| 来源 | 本地路径 | 关系 |
|------|----------|------|
| templates/Dockerfile.template | template/Dockerfile-alpine.template | 拆分（jinja2 占位符改 `{VERSION}`/`{ALPINE_VERSION}`） |
| Makefile.template、apply-templates.sh | template/update.sh + template/apply-templates.sh | 重写（bash + sed） |
| — | get_versions.sh | 本地新增（loongarch64-releases/redis_exporter releases） |

## 改动清单

- 基础镜像: `alpine:{{ alpine_version }}`（container-ci 默认 3.24）→ `alpine:{ALPINE_VERSION}`（3.24，集中管理）
- FROM 不带 registry 前缀（约束 2）；标签补齐短别名与 latest

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} | update.sh | redis_exporter 版本号 |
| {ALPINE_VERSION} | update.sh | 基础镜像版本（3.24） |

## 上游同步清单

1. loongarch64-releases/redis_exporter 发新版后 get_versions.sh 自动报出

## LoongArch64 约束

- 二进制来自 loongarch64-releases 的 loong64 构建

## 已知问题

- 无未解决问题（渲染结果已与 container-ci 旧流水线产物逐行比对，仅 FROM 不同）

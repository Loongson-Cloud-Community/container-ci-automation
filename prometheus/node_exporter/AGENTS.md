# prometheus/node_exporter

## 上游信息

| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/loongarch64-releases/node_exporter（release 版本号 = loong64 二进制同源） |
| 构建定义来源 | container-ci `prometheus/node_exporter/template/templates/`（jinja2 模板，2026-12-23 迁移基线） |
| 上游渲染方式 | jinja2（`{{ node_exporter_version }}`）+ Makefile |

## 映射表

| 来源 | 本地路径 | 关系 |
|------|----------|------|
| templates/Dockerfile.template | template/Dockerfile-busybox.template | 拆分（jinja2 占位符改 `{*}`） |
| Makefile.template、apply-templates.sh | template/update.sh + template/apply-templates.sh | 重写（bash + sed） |
| — | get_versions.sh | 本地新增（loongarch64-releases/node_exporter release latest） |

## 改动清单

- 基础镜像: builder `alpine:3.23.4` → `alpine:3.24`；运行基座
  `prometheus/busybox@sha256:d354…`（**按摘要固定**，与 container-ci 一致）→ 去 registry 前缀；
  值集中在 template/update.sh 的 `busybox_ref`
- 标签: 补齐 `{minor_version}` / `{major_version}` 短别名与 latest（container-ci 仅 `{version}`）

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} / {ALPINE_VERSION} / {BUSYBOX_REF} | update.sh | 版本 / builder 版本 / 运行基座（摘要引用） |

## 上游同步清单

1. loongarch64-releases/node_exporter 发新版后自动报出
2. 运行基座 digest 需要更新时改 update.sh 的 `busybox_ref`

## LoongArch64 约束

- 二进制来自 loongarch64-releases；运行基座为 LoongSon 维护的 glibc busybox（digest 固定）

## 已知问题

- 无未解决问题（渲染结果已与 container-ci 旧流水线产物逐行比对，仅 FROM 不同）

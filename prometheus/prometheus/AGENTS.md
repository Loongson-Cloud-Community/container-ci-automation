# prometheus/prometheus

## 上游信息

| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/prometheus/prometheus（release 版本号） |
| 构建定义来源 | container-ci `prometheus/prometheus/template/templates/`（jinja2 模板，2026-12-23 迁移基线） |
| loong64 二进制 | https://github.com/loongarch64-releases/prometheus（release 资产） |
| 上游渲染方式 | jinja2（`{{ prometheus_version }}`）+ Makefile 封装 docker build/push |

## 映射表

| 来源 | 本地路径 | 关系 |
|------|----------|------|
| templates/busybox-Dockerfile.template | template/Dockerfile-busybox.template | 拆分（jinja2 占位符改 `{VERSION}`/`{ALPINE_VERSION}`/`{BUSYBOX_REF}`/`{DISTROLESS_REF}`） |
| templates/distroless-Dockefile.template | template/Dockerfile-distroless.template | 拆分（同上） |
| templates/Makefile.template、apply-templates.sh（jinja2） | template/update.sh + template/apply-templates.sh | 重写（bash + sed；Makefile 不迁移，build.py 直接 docker buildx） |
| — | get_versions.sh | 本地新增（prometheus/prometheus release latest） |

## 改动清单

- 基础镜像: builder `alpine:3.23.4` → `alpine:3.24`（对齐仓库统一版本）；
  运行基座 `prometheus/busybox:glibc-1.37.0` / `distroless/static-debian12:latest`
  → 不带 registry 前缀（约束 2，CI 侧 buildkitd mirror 解析到 lcr 同名仓库）；值集中在 template/update.sh
- 标签: 补齐短别名 `{minor_version}-{口味}` / `{major_version}-{口味}`（container-ci 仅 `{version}-{口味}`）；
  不设默认口味与 latest（container-ci 亦无）
- 可构建判据: update.sh 校验 loong64 release 资产真实可下载（避免上游发版而资产 404，见 docs/02 2026-11-05）

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} | update.sh | Prometheus 版本号 |
| {ALPINE_VERSION} | update.sh | builder 基础镜像版本（3.24） |
| {BUSYBOX_REF} | update.sh | busybox 运行基座引用 |
| {DISTROLESS_REF} | update.sh | distroless 运行基座引用 |

## 上游同步清单

1. loongarch64-releases/prometheus 发新版后 get_versions.sh 自动报出
2. 运行基座 `prometheus/busybox` / `distroless/static-debian12` 有新版本时，改 update.sh 中的 ref

## LoongArch64 约束

- 二进制来自 loongarch64-releases 的 loong64 构建（上游不发布 loong64 产物）
- 运行基座为 LoongSon 维护的 glibc busybox / distroless（lcr 同名仓库）

## 已知问题

- 无未解决问题（渲染结果已与 container-ci 旧流水线产物逐行比对，仅 FROM 基础镜像按本仓库约束不同）

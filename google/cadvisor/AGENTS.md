# google/cadvisor

## 上游信息

| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/loongarch64-releases/cadvisor（release 版本号 = loong64 二进制同源） |
| 构建定义来源 | container-ci `google/cadvisor/template/templates/`（jinja2 模板，2026-12-23 迁移基线） |
| 上游渲染方式 | jinja2（`{{ cadvisor_version }}`）+ Makefile |

## 映射表

| 来源 | 本地路径 | 关系 |
|------|----------|------|
| templates/Dockerfile.template | template/Dockerfile-alpine.template | 拆分（jinja2 占位符改 `{CADVISOR_VERSION}`/`{ALPINE_VERSION}`） |
| templates/entrypoint.sh、healthcheck.sh | template/ 同名文件 | 1:1 拷贝（apply 时复制进构建目录） |
| Makefile.template、apply-templates.sh | template/update.sh + template/apply-templates.sh | 重写（bash + sed） |
| — | get_versions.sh | 本地新增（loongarch64-releases/cadvisor releases） |

## 改动清单

- 基础镜像: `alpine:3.23` → `alpine:3.24`（对齐仓库统一版本），builder/runtime 两段同改；
  FROM 不带 registry 前缀（约束 2）
- 占位符命名: 用 `{CADVISOR_VERSION}` 而非 `{VERSION}`——模板内 `ARG VERSION=` 的 shell 引用
  `${VERSION}` 与 `{VERSION}` 占位符字符串相撞，通用占位符会把 `${VERSION}` 破坏为 `$x.y.z`
  （踩坑记录见 docs/02）；`ARG` 渲染后仍为 `VERSION=<版本>`
- 标签: 补齐 `{minor_version}` / `{major_version}` 短别名与 latest

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {CADVISOR_VERSION} | update.sh | cAdvisor 版本号（写入 ARG VERSION） |
| {ALPINE_VERSION} | update.sh | 基础镜像版本（3.24） |

## 上游同步清单

1. loongarch64-releases/cadvisor 发新版后 get_versions.sh 自动报出
2. 模板占位符命名约束见改动清单（避免与 shell/Dockerfile 变量字符串相撞）

## LoongArch64 约束

- 二进制来自 loongarch64-releases 的 loong64 构建（单文件资产 `cadvisor`）

## 已知问题

- 无未解决问题（渲染结果已与 container-ci 旧流水线产物逐行比对，仅 FROM 不同）

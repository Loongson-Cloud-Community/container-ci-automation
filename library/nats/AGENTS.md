# library/nats

## 上游信息

| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/nats-io/nats-server（tag `v{version}`，release 资产含 SHA256SUMS） |
| 构建定义来源 | container-ci `library/nats/resources/`（docker-library 风格 jq-template 工具链，2026-12-23 迁移基线） |
| 上游渲染方式 | jq-template（`Dockerfile-alpine.template` + versions.sh → versions.json，jq-template.awk 渲染） |

## 映射表

| 来源 | 本地路径 | 关系 |
|------|----------|------|
| resources/Dockerfile-alpine.template | template/Dockerfile-alpine.template | 拆分（jq-template 表达式改 `{VERSION}`/`{ALPINE_VERSION}`/`{SHA256_LOONG64}`） |
| resources/nats-server.conf、docker-entrypoint.sh | template/ 同名文件 | 1:1 拷贝 |
| resources/versions.sh + update.sh + apply-templates.sh（jq-template.awk） | template/update.sh + template/apply-templates.sh | 重写（bash + sed：取 SHA256SUMS 的 loong64 校验和） |
| — | get_versions.sh | 本地新增（nats-io/nats-server git tag，排除 rc/beta） |

## 改动清单

- 基础镜像: `alpine:3.22`（container-ci）→ `alpine:3.24`（对齐仓库统一版本，集中管理）；
  FROM 不带 registry 前缀（约束 2）
- 标签: 保留 container-ci 标签族（latest / {version} / alpine / {version}-alpine）+ `{minor_version}-alpine`；
  **去掉 `{version}-alpine3.22` 式含基础镜像版本的标签**（变体/标签命名约束）
- 架构 case 收敛为 loong64（上游模板含多架构 case，本仓库只服务 loong64；
  非 loong64 架构显式报错保留）
- 可构建判据: update.sh 同时校验 SHA256SUMS 与资产存在（tag 可能先于资产上传）

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} | update.sh | nats-server 版本号（ENV NATS_SERVER） |
| {ALPINE_VERSION} | update.sh | 基础镜像版本（3.24） |
| {SHA256_LOONG64} | update.sh | loong64 发行包 sha256（release 资产 SHA256SUMS） |

## 上游同步清单

1. nats-io/nats-server 发新版后 get_versions.sh 自动报出
2. 上游 SHA256SUMS 资产格式变化时 update.sh 的解析会显式报错

## LoongArch64 约束

- 只认 `linux-loong64` 发行包（模板内非 loong64 架构显式报错）

## 已知问题

- 无未解决问题（渲染结果已与 container-ci 旧流水线产物逐行比对，仅 FROM 与生成警告头注释不同）

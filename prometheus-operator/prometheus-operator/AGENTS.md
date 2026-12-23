# prometheus-operator/prometheus-operator

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/prometheus-operator/prometheus-operator |
| 分支 | tag `v{version}`（update.sh 构建时浅克隆该 tag 为构建上下文） |
| 上次同步 commit | `v0.96.0`（2026-12-23，迁移基线；update.sh 构建时按 tag 克隆） |
| 上游渲染方式 | container-ci 自维护构建 Dockerfile（多阶段：apt golang 源码编译 → busybox 运行） |

## 映射表

| 来源 | 本地路径 | 关系 |
|------|----------|------|
| container-ci prometheus-operator-builder.Dockerfile | template/Dockerfile-busybox.template | 拆分（运行基座改 `{BUSYBOX_REF}` 占位符） |
| 上游源码树（tag checkout） | dockerfiles/{version}/busybox/ | update.sh 克隆（构建上下文，gitignored） |
| container-ci apply-templates.sh（内嵌 docker build/push） | template/update.sh + apply-templates.sh | 重写（克隆 + 落位 Dockerfile；构建交给 build.py） |
| — | get_versions.sh | 本地新增（prometheus-operator/prometheus-operator release latest） |

## 改动清单

- 运行基座: `prometheus/busybox:glibc-1.37.0` → `{BUSYBOX_REF}`（去 registry 前缀，约束 2），
  值集中在 template/update.sh
- builder 基础镜像: 保持 `debian:unstable`（**偏离「Debian 统一 forky」约束的显式例外**）：
  需要 apt 版 golang 编译源码，sid 的 golang 版本跟随上游 go.mod 要求；sid 含 loong64 架构
- 构建上下文 = 上游源码 tag checkout，我们的 Dockerfile 覆盖上游同名文件
- 标签: 补齐 `{minor_version}` / `{major_version}` 短别名与 latest（container-ci 仅 `{version}`）

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {BUSYBOX_REF} | update.sh | 运行基座引用（prometheus/busybox:glibc-1.37.0） |

## 上游同步清单

1. 上游发新版后 get_versions.sh 自动报出；tag 不存在时 update.sh 克隆显式失败
2. 上游构建方式变化（Makefile target `operator` 等）时同步 template/Dockerfile-busybox.template
3. debian:unstable 例外的存续性：若 lcr 停发 `library/debian:unstable`，
   改 `debian:forky` 并验证 apt golang 版本满足上游 go.mod

## LoongArch64 约束

- 源码内 `make operator` 在 loong64 上原生编译（Go 支持 loong64）
- builder 例外用 debian:unstable（见改动清单）；运行基座为 LoongSon 维护的 glibc busybox

## 已知问题

- builder `debian:unstable` 依赖 lcr 的 `library/debian:unstable` 镜像（container-ci 时期发布）；
  该 tag 的持续维护方待确认，兜底方案见上游同步清单第 3 条

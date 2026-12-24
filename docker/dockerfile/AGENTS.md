# docker/dockerfile

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/moby/buildkit（git tag `dockerfile/X.Y.Z[-labs]`，dockerfile 前端发布 tag） |
| 模板基线 | 上游 frontend/dockerfile/cmd/dockerfile-frontend/Dockerfile + container-ci scripts/modify.py 补丁输出（提取为公共模板） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| frontend/dockerfile/cmd/dockerfile-frontend/Dockerfile | template/Dockerfile-default.template | **提取公共模板**（modify.py 补丁固化；{GO_VERSION} 随上游） |
| moby/buildkit 源码树（含 .git） | dockerfiles/{version}/default/ | update.sh 按 tag 克隆（构建期 git describe 取版本，不能剥离 .git） |
| container-ci scripts/modify.py（python 补丁器） | 模板固化 | 重写为一次性固化（不再运行时跑 python） |

## 改动清单
- modify.py 补丁固化：`## syntax` 注释首行、`ARG ALPINE_VERSION=` 清空、`ARG XX_VERSION=1.6.1`
  （tonistiigi/xx 的 loong64-capable 固定版，**遗留 pin**，xx 升官方 loong64 后可更新）；
  golang:1.1X 旧式声明的替换分支保留在历史语义中（当前上游不触发）
- `ARG GO_VERSION` 值改 {GO_VERSION}（update.sh 从上游 Dockerfile 解析，不硬编码）
- 项目/工作流命名：`docker/dockerfile` + `docker-dockerfile.yml`（container-ci 误用 library-dockerfile.yml）
- rc 轨道不迁移（get_versions 仅 X.Y.Z 与 -labs）

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {GO_VERSION} | update.sh | Go 版本线（上游 ARG 声明） |

## 上游同步清单
1. moby/buildkit 发新 dockerfile/* tag 后自动报出；上游 Dockerfile 大改时重新提取模板核对补丁
## LoongArch64 约束
- xx 交叉编译工具钉 1.6.1（含 loong64）；构建上下文需保留 .git（git describe 版本注入）
## 已知问题
- xx:1.6.1 / Go 基座经 docker.io mirror 解析，依赖 lcr 同步状态
- container-ci 的 resources/* 为无主 gitlink（其 checkout 告警根因），随停用在 container-ci 侧清理

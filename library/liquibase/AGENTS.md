# library/liquibase

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | https://github.com/liquibase/liquibase（release，tag v{version}） |
| 模板基线 | 上游 v5.0.5 的 docker/Dockerfile.alpine（2026-12-23 提取为公共模板） |
| lpm 资产 | https://github.com/loongarch64-releases/liquibase-package-manager（含 loong64 zip） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| 上游 docker/Dockerfile.alpine | template/Dockerfile-alpine.template | **提取公共模板**（container-ci 补丁固化，见改动清单） |
| docker-entrypoint.sh / liquibase.docker.properties | dockerfiles/…/alpine/ | update.sh 按 tag 从上游 docker/ 拷贝（1:1） |

## 改动清单
- 基础镜像: `alpine:3.24`（上游同版本；占位符化 + 对齐仓库统一版本，集中管理）
- container-ci 补丁固化: ① arch case 增加 `loongarch64) DOWNLOAD_ARCH="-loong64"`；
  ② lpm 下载地址 → loongarch64-releases（loong64 资产唯一来源）；③ lpm 校验和不适用 loong64 资产 → 删除该校验
- **恢复 liquibase 发行包校验**（上游自带 LB_SHA256 保留）：sha256 由 update.sh 本地下载计算
  （container-ci 旧流水线删校验的做法不再延续）
- 旧版本分支（<=4.0.2 的 liquibase/docker 上下文）不迁移（仅新版本线）

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} / {LB_SHA256} | update.sh | Liquibase 版本 / 发行包 sha256（本地计算） |
| {LPM_VERSION} | update.sh | lpm 版本（loongarch64-releases 最新 release） |
| {ALPINE_VERSION} | update.sh | 基础镜像版本（3.24） |

## 上游同步清单
1. liquibase/liquibase 发新版后自动报出；上游 docker/ 布局或 ARG 变化时重新提取模板
## LoongArch64 约束
- lpm 走 loongarch64-releases 构建（上游 lpm release 无 loong64 资产）
## 已知问题
- 无未解决问题

# library/tomcat

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/docker-library/tomcat |
| 分支 | master |
| 上次同步 commit | `4b60b8af16a3`（2026-12-23，迁移基线；update.sh 构建时浅克隆最新 HEAD） |
| 上游渲染方式 | jq-template（`Dockerfile.template` + `versions.sh` 抓 Apache 发布版本 → `versions.json`，`apply-templates.sh` 生成 `{X.Y}/{jdkN,jreN}/{temurin-jammy,noble,resolute}/Dockerfile`，生成物入库） |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| {X.Y}/jdkN/temurin-noble/Dockerfile | dockerfiles/{version}/jdkN/Dockerfile | 上游直下（update.sh 下载 + sed 基础镜像，erlang 模式） |
| versions.sh / update.sh / Dockerfile.template / apply-templates.sh / from.jq / shared.jq | — | 上游渲染链，本地不映射（直接消费生成物） |
| versions.json | — | 上游生成物，get_versions.sh 只读取其 version 字段 |
| {X.Y}/jreN/、temurin-jammy、temurin-resolute | — | 不迁移：jre 变体与冗余发行版目录（见改动清单） |
| generate-stackbrew-library.sh / README / LICENSE | — | 上游官方镜像库元数据与文档，不映射 |
| — | get_versions.sh | 本地新增（读上游 versions.json） |
| — | config.yml | 本地新增 |

## 改动清单

- 变体: 上游每 JDK 线按 `{jdkN,jreN} × {temurin-jammy,noble,resolute}` 展开 →
  本地只保留 **jdk8 / jdk17 / jdk21 / jdk25** 且单一发行版目录（优先 temurin-noble，
  上游调整时回退到任一 temurin-* 目录）；**jre* 不迁移**（本地 library/eclipse-temurin 只构建 JDK）、
  **jdk11 不迁移**（本地 temurin 无 11 线）
- 基础镜像: `eclipse-temurin:{N}-jdk-{suite}` → `eclipse-temurin:{N}`（本地 library/eclipse-temurin 的
  `{major_version}` tag）；FROM 不带 registry 前缀（约束 2）
- 标签: container-ci 的 `-temurin` / `-temurin-forky` 多套标签族收敛为
  `{version}-{变体}` / `{minor_version}-{变体}` / `{major_version}-{变体}`（如 `9.0.125-jdk17`、`9.0-jdk17`、`9-jdk17`）
- 模式: erlang 模式（上游提交成品 Dockerfile，apply-templates.sh 空操作）；
  update.sh 校验 `ENV TOMCAT_VERSION`，版本不符时显式报错

## 变量表

| 变量 | 来源 | 说明 |
|------|------|------|
| JDK_VARIANTS | update.sh | 构建的 JDK 变体列表（与 config.yml variants 逐字对应） |

## 上游同步清单

1. 上游新增 JDK 版本线（如 jdk26）：确认 library/eclipse-temurin 有对应版本线后，
   同步 config.yml variants 与 update.sh 的 `JDK_VARIANTS`
2. 上游淘汰/新增版本线（9.0 / 10.1 / 11.0）时 get_versions.sh 自动跟随 versions.json，无需改动
3. 上游若改变目录布局（temurin-* 发行版目录或 ENV 字段名），update.sh 校验会显式报错

## LoongArch64 约束

- 基础镜像 library/eclipse-temurin 为 LoongArch 源码构建（zero VM），见其 AGENTS.md；
  当前仅 8 / 17 / 21 / 25 版本线，故 jdk11 / jre* 变体不迁移

## 已知问题

- 相对 container-ci 旧流水线少两组标签族（`-temurin[-forky]`）与 jre* / jdk11 变体，
  需要时按上游同步清单第 1 条扩展（jre 需先扩展 library/eclipse-temurin）
- 生成的 Dockerfile 已与 container-ci 旧流水线产物逐行比对，仅 FROM 基础镜像按本仓库约束不同

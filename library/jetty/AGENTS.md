# library/jetty

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/jetty/jetty-docker（渲染骨架）+ Maven Central（版本判据） |
| 分支 | — |
| 上次同步 commit | container-ci `library/jetty/template/`（2026-12-23 迁移基线：baseDockerfile{,-slim,-alpine} 与其生成链） |
| 上游渲染方式 | `baseDockerfile{,-slim,-alpine}` + `update.sh`（maven-metadata 取版本 → 逐目录生成 Dockerfile）；container-ci 以 `eclipse-temurin/{line}/{jdkN,jreN}/` 目录承载 |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| baseDockerfile-slim | template/Dockerfile-debian.template | 拆分（`FROM IMAGE:TAG`→`{BASE_IMAGE}`、`ENV JETTY_VERSION VERSION`→`{JETTY_VERSION}`） |
| baseDockerfile-alpine | template/Dockerfile-alpine.template | 拆分（同上） |
| baseDockerfile | — | 非 slim/非 alpine 口味，本地不迁移 |
| docker-entrypoint.sh、generate-jetty-start.sh | template/ 同名文件 | 1:1 拷贝 |
| update.sh（版本解析 + 生成） | template/update.sh + template/apply-templates.sh | 重写（拆分：update.sh 取版本元数据→versions.json；apply-templates.sh 按变体渲染，逐行推导基础镜像） |
| eclipse-temurin/{line}/{jdkN,jreN}/Dockerfile | dockerfiles/{version}/{variant}/ | 生成物（原为 container-ci 提交的生成物，现由本地渲染） |
| — | get_versions.sh | 本地新增（Maven Central maven-metadata，按版本线取最新） |
| — | config.yml | 本地新增 |

## 改动清单

- 变体: 上游按 `{jdkN,jreN} × {-alpine}` 展开 → 本地只保留 **jdk17 / jdk21 / jdk25 × debian/alpine**
  （jre* 不迁移：本地 library/eclipse-temurin 只构建 JDK；jdk11 不迁移：本地 temurin 无 11 线）
- 基础镜像: `eclipse-temurin:{N}-jdk[-alpine]`（container-ci 写法）→ `eclipse-temurin:{N}[-alpine]`
  （本地 library/eclipse-temurin 的 `{major_version}` / `{major_version}-alpine` tag）；
  由变体名逐行推导（`eclipse-temurin:${variant#jdk}`），不逐变体硬编码；FROM 不带 registry 前缀（约束 2）
- 标签: container-ci 的 `-eclipse-temurin` 标签族与 jdk25 通用标签收敛为
  `{version}-{变体}` / `{minor_version}-{变体}` / `{major_version}-{变体}`（如 `12.1.16-jdk21`、`12.1-jdk21`、`12-jdk21`）；
  注意 9.4 线版本号（`9.4.58.v20250814`）非 a.b.c 语义格式，三个变量都等于原串（docs/01 版本变量规则），
  该线不产生 `9.4-jdk21` 式短标签
- 模式: 模板模式（update.sh → versions.json，apply-templates.sh 渲染 + 占位符校验）

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {JETTY_VERSION} | update.sh（versions.json） | 完整 Jetty 版本号 |
| {BASE_IMAGE} | apply-templates.sh | 由变体名推导的本地 eclipse-temurin 基础镜像 |

## 上游同步清单

1. 新增/淘汰 Jetty 版本线（如 12.2）：同步 get_versions.sh 的 `MAJOR_LINES`
2. 上游 KEYS（JETTY_GPG_KEYS）变更时同步两个模板内联的 key 列表
3. 上游新增 JDK 版本线：确认 library/eclipse-temurin 有对应版本线后，同步 config.yml variants 与 apply-templates.sh 的 `VARIANTS`

## LoongArch64 约束

- 基础镜像 library/eclipse-temurin 为 LoongArch 源码构建（zero VM），当前仅 8 / 17 / 21 / 25 版本线，
  故 jdk11 / jre* 变体不迁移

## 已知问题

- 相对 container-ci 旧流水线少 jre* / jdk11 变体与 `-eclipse-temurin` 标签族，
  需要时按上游同步清单第 3 条扩展（jre 需先扩展 library/eclipse-temurin）
- 生成的 Dockerfile 已与 container-ci 旧流水线产物逐行比对，仅 FROM 基础镜像按本仓库约束不同

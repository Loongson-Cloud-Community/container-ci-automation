# influxdb

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/influxdata/influxdata-docker |
| 分支 | master |
| 上次同步 commit | 79f79f53daa2（本次迁移核对的上游 HEAD） |
| 版本来源 | https://github.com/influxdata/influxdb（git tag，get_versions.sh 取各主版本线最新） |
| 上游渲染方式 | 成品 Dockerfile（每版本线一个目录，无模板渲染） |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| influxdb/{MINOR}/alpine/Dockerfile（1.x 线） | template/Dockerfile-v1.template | 重写（loong64 二进制替换下载/验签逻辑） |
| influxdb/{MINOR}/alpine/Dockerfile（2.x 线） | template/Dockerfile-v2.template | 重写（同上） |
| influxdb/{MINOR}-core/Dockerfile（3.x 线） | template/Dockerfile-v3.template | 重写（同上 + ubuntu → debian） |
| influxdb/{MINOR}/alpine/entrypoint.sh / influxdb.conf / init-influxdb.sh（1.x 线） | dockerfiles/{version}/v1/（构建时下载） | 运行时依赖 |
| influxdb/{MINOR}/alpine/entrypoint.sh / default-config.yml（2.x 线） | dockerfiles/{version}/v2/（构建时下载） | 运行时依赖 |
| influxdb/{MINOR}-core/entrypoint.sh（3.x 线） | dockerfiles/{version}/v3/（构建时下载） | 运行时依赖 |
| — | template/update.sh | 本地新增（旧流水线 dockerfile-maker.sh 的元数据部分 + 上下文下载） |
| — | template/apply-templates.sh | 本地新增（旧 dockerfile-maker.sh 的渲染部分） |
| — | get_versions.sh | 本地新增（旧 fetch_versions.sh 重写） |

## 改动清单

- 迁移: 自 Loongson-Cloud-Community/container-ci 的 library/influxdb（ci.sh / fetch_versions.sh / process_version.sh / lib.sh + resources/Dockerfile.v{1,2,3}）重构为本仓库 config.yml + template 风格；processed_versions.txt 原样迁移
- 模板: 由旧 resources/Dockerfile.v{1,2,3} 派生，`__INFLUXDB_VER__`/`__DASEL_VER__`/`__INFLUX_CLI_VER__` 改为 {VAR} 占位符；FROM 保持上游通用形式，不加 registry 前缀
- 基础镜像: 1.x/2.x alpine:latest → alpine:{ALPINE_VERSION}=3.24（上游 3.23）；3.x debian:unstable-slim → debian:{DEBIAN_VERSION}-slim=forky（上游为 ubuntu:24.04，无 loong64；Debian 统一 forky）
- 二进制来源: 上游 dl.influxdata.com 官方二进制 + gpg 验签 + 架构 case → loongarch64-releases 的 influxdb/influx-cli/dasel loong64 预编译包；删除 gpg 验签、gnupg 依赖与架构分支（dasel 同时去掉 sha256 校验）
- 上游同步修复: 3.x `ENV LOG_FILTER` → `ENV INFLUXDB3_LOG_FILTER`（上游 3.10-core 起改名，旧流水线未跟进）
- 2.x 旧线兼容: 版本线 <= 2.8 的 setpriv → su-exec（apply-templates.sh 按版本条件替换；上游该线 entrypoint 用 su-exec，上下文文件按线下载天然一致）
- 版本来源: 上游无版本清单 → get_versions.sh 取 git tag 各主版本线最新一个；0.x 过滤与 IGNORE_VERSIONS（2.10.0）沿用旧流水线
- tag: 沿用旧流水线 `<version>-alpine` 命名（3.x 为 debian 基础但保留 -alpine 后缀以兼容既有引用），新增 `{minor_version}-alpine` 浮动 tag；不发 latest（旧流水线亦未发）

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {DASEL_VER} | update.sh | v2 从上游该线 Dockerfile 提取的 dasel 发行版号（含 v 前缀） |
| {INFLUX_CLI_VER} | update.sh | v2 从上游该线 Dockerfile 提取的 influx-cli 版本 |
| {ALPINE_VERSION} / {DEBIAN_VERSION} | update.sh | 基础镜像版本 |

## 上游同步清单

1. 新版本线（2.11、3.13-core …）由 get_versions.sh 自动纳入；若 influxdata-docker 尚未跟进（缺 influxdb/{MINOR}/alpine 或 {MINOR}-core 目录），update.sh 下载 404 报错，此时暂缓该版本
2. 三线 Dockerfile 结构差异大，上游各线依赖列表/逻辑变化时须逐线对比对应模板
3. 上游上下文文件清单变化（新增/删除 Dockerfile COPY 的文件）时同步 update.sh 的 aux_files 与模板 COPY 行
4. v2 的 dasel/influx-cli 版本提取正则依赖上游 Dockerfile 写法（TomWright/dasel/releases/download/ 与 ENV INFLUX_CLI_VERSION），格式变化时更新 update.sh
5. 上游环境变量改名需跟进（3.10 起 LOG_FILTER → INFLUXDB3_LOG_FILTER 曾发生一次，见改动清单）

## LoongArch64 约束

- influxdb / influx-cli / dasel 上游官方发布无 loong64 资产，统一取 loongarch64-releases 预编译包，无法做 gpg/sha256 验签
- 3.x 上游基础镜像 ubuntu:24.04 无 loong64，改用 debian forky-slim

## 已知问题

- get_versions.sh 的 IGNORE_VERSIONS 含 2.10.0（旧流水线遗留标记，原因未记录）；确认该版本可构建后移除

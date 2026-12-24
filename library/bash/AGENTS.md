# library/bash

## 上游信息
| 字段 | 值 |
|------|-----|
| 版本上游 | GNU FTP https://ftp.gnu.org/gnu/bash（tarball + bash-X.Y-patches/，元数据唯一判据） |
| 模板基线 | container-ci `library/bash/sources/5.2/Dockerfile` 生成物（docker-library/bash fork，2026-12-24 提取为公共模板） |

## 映射表
| 来源 | 本地路径 | 关系 |
|------|----------|------|
| sources/{X.Y}/Dockerfile（docker-library 工具链生成物） | template/Dockerfile-alpine.template | **提取公共模板**（版本值→占位符；补丁文件不入库，构建期自下载） |
| sources/versions.sh + apply-templates.sh（jq/go-template 工具链） | template/update.sh + get_versions.sh | 重写为纯 bash（FTP 元数据解析），不引入 gawk/jq-template 依赖 |

## 改动清单
- 基础镜像 `alpine:{ALPINE_VERSION}`=3.24（对齐仓库统一版本，覆盖 fork 的 3.21）
- gpg keyserver 固化补丁：HKP 拉取（keyserver.ubuntu.com）在多数网络环境被阻断 →
  改 HTTPS 端点 `keyserver.ubuntu.com/pks/lookup`（curl | gpg --import，docs/02 nginx 同款根因）
- 版本轴 = 完整版本 X.Y.Z（Z=官方补丁号）；{minor_version} 即 container-ci 的版本线 tag
- 版本语义：基线 tarball 取该线补丁号 <= Z 的最高 re-roll（如 bash-5.2.37.tar.gz），
  补丁区间 (基线号, Z] 由 Dockerfile 构建期自 FTP 下载并 gpg 校验，上下文无需补丁文件

## 变量表
| 占位符 | 来源 | 说明 |
|--------|------|------|
| {VERSION} / {BASELINE} | update.sh | 完整版本 / 基线 tarball 版本名 |
| {BASELINE_PATCH} / {LATEST_PATCH} | update.sh | 基线补丁号 / 补丁上限 |
| {ALPINE_VERSION} | update.sh | 基础镜像版本（3.24） |

## 上游同步清单
1. GNU 发新补丁/新版本线后 get_versions.sh 自动报出；4.3/5.0 沿 container-ci 忽略清单（原因未记载）
2. FTP 目录布局或 re-roll 约定变化时 update.sh 判据报错
## LoongArch64 约束
- 源码构建（alpine 工具链），无二进制资产依赖
## 已知问题
- container-ci 的 docker-library fork 工具链（versions.sh/jq-template.awk）不随迁，元数据解析重写

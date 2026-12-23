# library/gcc

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/docker-library/gcc |
| 分支 | master |
| 上次同步 commit | `bb6fb4e9139a`（2026-12-23，模板基线：由该 HEAD 的 `Dockerfile.template` 占位符化 + LoongArch 改动而来） |
| 上游渲染方式 | jq-template（`Dockerfile.template` + `versions.sh` 从 sourceware 抓版本/压缩格式 → `versions.json`，`apply-templates.sh` 生成 `{N}/Dockerfile`） |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| Dockerfile.template | template/Dockerfile-debian.template | 拆分/重写（jq-template 表达式改占位符 + LoongArch 改动，见改动清单） |
| versions.sh | template/update.sh | 重写（上游 versions.json 为唯一判据：取版本线的 version/compression；Debian suite 固定 forky） |
| apply-templates.sh | template/apply-templates.sh | 重写（jq 提取 + sed 渲染，占位符渲染后校验） |
| versions.json | template/versions.json | 生成物（gitignored），精简为 version/compression/debian_version |
| {N}/Dockerfile（生成物） | dockerfiles/{version}/debian/ | build.py 渲染产物，不提交 |
| generate-stackbrew-library.sh / README / LICENSE | — | 上游官方镜像库元数据与文档，不映射 |

## 改动清单

- 基础镜像: `buildpack-deps:bookworm/trixie` → `buildpack-deps:forky`（Debian 统一 forky 为 loong64 平台硬约束；
  值集中在 template/update.sh）；FROM 不带 registry 前缀（约束 2）
- LoongArch: `gnuArch` 三元组修正——`dpkg-architecture` 产出 `loongarch64-linux-gnu`，
  gcc configure 需要 `loongarch64-unknown-linux-gnu`，configure 前改写
- LoongArch: configure 参数 `--enable-languages=c,c++,fortran,go` → `c,c++,fortran`
  （go 无 loong64 支持）+ `--disable-bootstrap --disable-checking --disable-libsanitizer --disable-libvtv`
  （libsanitizer/libvtv 无 loong64 移植；bootstrap/checking 对交叉/zero 环境无意义）
- LoongArch: 去掉上游的 `abidiff` libstdc++ ABI 校验块（对本架构产物误报），保留 `ldconfig -v`
- 注释元数据行（Last Modified / Docker EOL）不落模板，EOL 跟踪以上游 versions.json 为准

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {GCC_VERSION} | update.sh | 上游 versions.json 的版本线当前版本（如 13.5.0） |
| {GCC_COMPRESSION} | update.sh | 源码 tarball 压缩格式（xz/bz2/gz） |
| {DEBIAN_VERSION} | update.sh | 基础镜像 suite（forky） |

## 上游同步清单

1. 上游新增版本线（如 17/）时 get_versions.sh 自动发现，无需改动
2. 上游 Dockerfile.template 结构变化时，重新占位符化并核对三条 LoongArch 改动是否仍需保留
3. 不构建主版本线 12（get_versions.sh 的 `EXCLUDED_MAJORS`，见 LoongArch64 约束）

## LoongArch64 约束

- **GCC 12 不支持 LoongArch**，不构建该版本线（container-ci 迁移结论，见 get_versions.sh）
- Debian 基础镜像固定 forky（全局硬约束）
- configure 改动见改动清单（go / libsanitizer / libvtv / bootstrap / abidiff）

## 已知问题

- 无未解决问题（渲染结果已与 container-ci 旧流水线产物逐行比对：三条 LoongArch 改动一致，
  差异仅为上游新增的下载超时改进与 FROM 基础镜像按本仓库约束不同）

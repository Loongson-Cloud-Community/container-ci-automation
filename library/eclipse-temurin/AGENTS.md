# library/eclipse-temurin

## 上游信息

| 字段 | 值 |
|------|-----|
| 仓库 | https://github.com/adoptium/containers |
| 分支 | main |
| 上次同步 commit | `e8aef0d983538c44cf3378649f8e42d29a26b520`（模板基线：由该 HEAD 的 `docker_templates/*.j2` 拆分而来） |
| 上游渲染方式 | jinja2（`generate_dockerfiles.py` 读 `config/temurin.yml` 的发行版配置，渲染 `docker_templates/*.j2` + `partials/*.j2`，元数据来自 Adoptium API） |

## 映射表

| 上游路径 | 本地路径 | 关系 |
|----------|----------|------|
| docker_templates/ubuntu.Dockerfile.j2 | template/Dockerfile-debian.template | 拆分/重写（ubuntu → debian forky；上游「下载二进制」段改为多阶段源码编译，见改动清单） |
| docker_templates/alpine-linux.Dockerfile.j2 | template/Dockerfile-alpine.template | 拆分/重写（同上） |
| docker_templates/partials/*.j2（10 个片段） | 上述两个模板（条件片段改为 `{BLOCK_*}`） | 拆分 |
| docker_templates/entrypoint.sh.j2 | template/entrypoint.sh.template | 拆分（两处 jinja 条件改占位符） |
| generate_dockerfiles.py + adoptium_api.py + architecture_config.py + config/temurin.yml | template/update.sh | 重写（bash + curl + jq：取 release_name 推导源码包资产名、下载 sha256） |
| 同上（渲染部分） | template/apply-templates.sh | 重写（jq 提取 + sed 渲染 + awk 注入 `{BLOCK_*}`） |
| — | get_versions.sh | 本地新增（上游 LTS + 最新 feature 版 ∩ 两个变体都能引导编译的主版本） |
| — | config.yml | 本地新增 |
| — | template/adoptium-gpg.asc | 本地新增（Adoptium 签名公钥，构建内做源码包 GPG 验签） |
| 8 / 11 / 17 / 21 / 25 / 27 下的 {jdk,jre} × {ubuntu,alpine,ubi,windows} 成品目录 | — | 上游生成物，不映射（仅作渲染比对基准） |
| docker_templates/ubi-minimal.Dockerfile.j2、servercore.Dockerfile.j2、nanoserver.Dockerfile.j2 | — | ubi / windows 变体本地不迁移 |
| 上游 jre 成品 | — | 本地不构建（image_type 固定 jdk） |
| dockerhub_doc_config_update.py、eol_checker.py、sanity.sh、test_*.py、requirements.txt、README.md、CONTRIBUTING.md、DISTRO_MAINTENANCE.md | — | 上游仓库维护/发布/测试脚本，与本地构建链路无关，不映射 |

## 改动清单

- **构建方式（最大差异）**: 上游下载 Adoptium 预编译二进制 → 本地**多阶段源码编译**。Adoptium 不发布 loongarch64 二进制，且上游 OpenJDK 没有 loongarch JIT 移植，因此 builder 阶段用引导 JDK 编译 Adoptium 源码包（`--with-jvm-variants=zero`），runtime 阶段照搬上游结构（包列表、ENV、entrypoint、verify、CMD）
- 变体: 上游按 `config/temurin.yml` 展开 ubuntu（resolute/noble/jammy）、ubi（9/10）、alpine（3.21–3.24）、windows → 本地只保留 **debian + alpine**
- 基础镜像: ubuntu 24.04/26.04 → `debian:forky`（LoongArch64 硬约束），alpine 3.21–3.24 → 仅 `3.24`；值集中在 template/update.sh，FROM 保持上游通用形式
- 版本线: 本地只构建 **8 / 17 / 21 / 25**——11 缺 Debian 引导包（Debian 无 openjdk-11）、27 缺 Alpine 引导包（Alpine 无 openjdk27），两变体必须同版本线故取交集（get_versions.sh 的 `MAJOR_VERSIONS`）
- 版本号: `{version}` = Adoptium `version_data.semver` 去掉 `+build` 段（如 `21.0.13`、`8.0.504`；JDK 8 上游 tag 习惯写 `8u504`，按 semver 形式才能拆出 `{major_version}`）
- JAVA_VERSION: 与上游同逻辑（8 用 `release_name`，其余 = `jdk-` + `openjdk_version` 再去掉 `-LTS`）
- 源码包资产名: 按 `release_name` 推导（8 去 `jdk` 前缀并删 `-`；其余去 `jdk-` 且 `+`→`_`），已与 GitHub release 资产逐一核对 8/11/17/21/25/27 六个版本；不走 GitHub API
- **configure 参数按主版本分支**（`{BLOCK_CONFIGURE_EXTRA}`，由 apply-templates.sh 生成）:
  - JDK9+：`--disable-warnings-as-errors`（gcc 16 会报新警告）+ `--with-version-pre=` + `--with-version-build=<N>`（N 从 `release_name` 的 `+N` 取）+ `--without-version-opt`，把默认的 `21.0.13-internal-adhoc.<user>.<dir>` 版本串修正为官方的 `21.0.13+9`（configure 级已验证 `VERSION_STRING := 21.0.13+9`、`VERSION_SHORT := 21.0.13`）
  - JDK8：老 configure **不认** `--disable-warnings-as-errors`，版本串改由 `--with-build-number=<bNN>` 决定（设了它才不会拼 `username_builddate` 后缀），已实测生成 `spec.gmk`、`FULL_VERSION=1.8.0_504-b01`
- 引导 JDK: builder 只装一个 `openjdk-{N}-jdk-headless`（debian）/ `openjdk{N}-jdk`（alpine），路径由容器内 `javac` 反推，不写死
- libpng LSX: 上游自带 libpng 在 `__loongarch_sx` 下自动开 LSX 路径却没有实现文件（链接报 `png_init_filter_functions_lsx`），用 `--with-extra-cflags=-DPNG_LOONGARCH_LSX_OPT=0` 命中其 `#ifndef` 守卫关闭
- GPG: 构建网络里 keyserver.ubuntu.com 的 hkp(11371) 与 443 均被 reset → 公钥 vendored 到 `template/adoptium-gpg.asc`，构建内 `--import` + 指纹校验 + `.sig` 验签（sha256 另校验，两者都保留）
- 依赖: debian 变体包列表新增 `openssl`——debian:forky 基础镜像不带该命令，而 entrypoint 的 `USE_SYSTEM_CA_CERTS` 流程要用它解析证书（上游 ubuntu 基础镜像自带）
- tag: `latest` 只给 debian；get_versions.sh 把最新 LTS 放到最后构建，使 `latest` 落在最新 LTS（与 Docker Hub 的 `latest` 指向一致）

## 变量表

| 占位符 | 来源 | 说明 |
|--------|------|------|
| {JAVA_VERSION} | update.sh | `ENV JAVA_VERSION` 的值（上游 `release_name` / `jdk-`+`openjdk_version`） |
| {DEBIAN_VERSION} / {ALPINE_VERSION} | update.sh | 基础镜像版本（`forky` / `3.24`） |
| {SOURCE_URL} | update.sh | Adoptium 源码包 URL（`.sig` / `.sha256.txt` 由同名后缀派生） |
| {BOOT_JDK_PACKAGE} | apply-templates.sh | 引导 JDK 包名（按主版本 + 变体） |
| {BLOCK_CONFIGURE_EXTRA} | apply-templates.sh | configure 的版本相关参数（JDK9+ / JDK8 两套，见改动清单） |
| {BLOCK_BINUTILS} {BLOCK_DEB_CURL} {BLOCK_DEB_FETCH_PKGS} {BLOCK_ALP_GNUPG} {BLOCK_LDSHARE} {BLOCK_VERIFY} {BLOCK_CMD} | apply-templates.sh | 按主版本的条件块：≥13 装 binutils、<22 装 curl、<25 首段装 wget+gnupg、≥11 做 CDS 预热与默认 jshell、安装校验命令 |
| {SHEBANG} {CACERTS_PATH} | apply-templates.sh | entrypoint 的解释器（debian=bash / alpine=sh）与 JVM truststore 路径（JDK8 多一层 `jre/`） |

## 上游同步清单

1. 上游 `docker_templates/*.j2` 新增条件分支 → 在 apply-templates.sh 补对应 `{BLOCK_*}`，并把块名加进 `ALL_BLOCKS` 初始化列表（否则占位符残留）
2. Adoptium 版本线增减 → get_versions.sh 的 `MAJOR_VERSIONS`，同时核对 Debian / Alpine 的 `openjdk-N` 引导包是否覆盖该线
3. 源码包命名规则变化 → update.sh 的 `ver_part` 推导（改完用 `--versions` + update.sh 实跑核对资产名）
4. 新主版本的 configure 选项变化 → `{BLOCK_CONFIGURE_EXTRA}` 的两套参数（JDK9+ / JDK8 的分界别照抄，要实测 `spec.gmk`）
5. Adoptium GPG key 指纹变更 → 两个模板里 `gpg --list-keys` 的指纹与 `template/adoptium-gpg.asc`
6. 上游若发布 loongarch64 二进制、或 OpenJDK 增加 loongarch JIT → 可回退到上游的下载二进制方式（当前多阶段源码编译是为绕开该缺口）

## LoongArch64 约束

- 上游 OpenJDK **没有 loongarch JIT 移植**（`src/hotspot/cpu` 只有 aarch64/arm/ppc/riscv/s390/x86/zero，master 亦然），本项目只能产出 **Zero VM**；Debian / Alpine 自带的 loong64 openjdk 同样是 Zero VM，正好用作引导
- 单版本全量编译约 **60 分钟**（引导 javac 自身也是解释执行），只在有新版本时触发
- Debian 基础镜像固定 `forky`，不随上游 ubuntu 版本变化；Alpine 为 loongarch64 移植树，`apk --print-arch` 输出 `loongarch64`（与 dpkg 的 `loong64` 命名不同）

## 已知问题

- **只能是 Zero VM（无 JIT）（未解决）**：上游 OpenJDK 的 `src/hotspot/cpu` 没有 loongarch，编译产物是纯解释执行的 `OpenJDK 64-Bit Zero VM`。功能完整（javac / jshell / CDS 均正常），但 CPU 密集型代码比 JIT 慢一个量级。出路：等上游加 loongarch JIT，或改用带 JIT 的龙芯 JDK（会偏离 Adoptium 源码）
- **11 / 27 版本线无法构建（未解决）**：分别缺 Debian 的 openjdk-11 与 Alpine 的 openjdk27 引导包，等对应包出现后再加回 `MAJOR_VERSIONS`
- **构建覆盖未完成（未解决）**：JDK 21 的 debian 变体已用容器配方编译并验证通过（`javac` / `jshell` / 编译运行类均正常，62 分钟）；渲染出的 Dockerfile 端到端构建、alpine 变体、以及 17 / 25 / 8 三条线仍在逐个验证

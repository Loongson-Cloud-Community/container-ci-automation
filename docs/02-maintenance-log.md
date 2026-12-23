# 维护记录（追加式日志）

> 记录「遇到过什么问题 → 根因 → 怎么修 → 适用范围 → commit」。
> 结构定义见 `01-project-structure.md`

## 写入约定

- **何时写**：修复构建错误、上游变更适配踩坑、迁移/重构中定位到根因的问题。
- **只追加**：已有条目永不改写、永不删除；写错就再加一条更正。
- **归属规则**：
  - 已解决的问题 → 只写这里；对应项目 AGENTS.md 的「已知问题」节删除该条。
  - 未解决且影响该项目构建的问题 → 留在项目 AGENTS.md 的「已知问题」节；解决后迁到这里。
  - 跨项目通用结论 → 只写这里（`通用经验` 节），项目 AGENTS.md 不重复。
- **禁止**：为"记录"而修改 `01`/`02`——文档不是修复对象。

## 条目模板

```
### YYYY-MM-DD {项目或 ci} — 一句话现象
- 现象:
- 根因:
- 修复:
- 适用范围: （单项目 / 所有项目 / CI）
- commit: {hash}
```

## 通用经验

- **sed 渲染模板时占位符之间不能有交叉依赖**：如上游 `from` 变量既要用于 FROM 行又要用于 `is_alpine` 判断，直接替换会破坏条件逻辑；应保留原值或在 update.sh 预计算整块（`2363ef7`）。
- **apply-templates.sh 内部操作的相对路径**：gawk/jq 访问模板文件前必须先 `cd` 到 template 目录，否则从 build.py 调用（cwd=template）与手动调用（cwd=仓库根）行为不一致（`d9dd59a`）。
- **jq 字符串拼接易漏引号**：构造 versions.json 提取命令时注意闭合，否则脚本运行到一半才报错（`79ca4ad`）。
- **上游 jinja/awk 混合模板必须拆成每变体一个独立模板**，拆分时先跑通上游原始脚本拿到最终 Dockerfile，再逐行对照提取变量（流程见 02）。
- **模板 FROM 保持上游通用形式**，registry 前缀只在推送时由 build.py 拼接；历史上曾在模板内写死前缀，已统一回归（`313637c`）。
- **变体目录名与 config.yml `variants[].name` 必须逐字一致**，否则 build.py 找不到 Dockerfile 静默跳过（`5f78920`）。

## 条目

### 2026-10-21 通用 — Alpine 变体构建在本机被代理阻断（环境问题）
- 现象: golang/alpine、httpd/alpine 构建时容器内 `wget: error getting response`（连 10.2.10.197:7890 代理）；debian 变体同环境正常。
- 根因: alpine 容器内 busybox wget 无法走本机 HTTPS 代理；debian 的 buildpack-deps 用完整 wget/证书链不受影响。
- 修复: 未解决（环境）。判断构建失败归属时先看是否卡在容器内 HTTPS 下载——是则为环境问题，不是模板问题；alpine 变体的实际构建验证需在 CI runner（无代理限制）上做。
- 适用范围: 所有含 alpine 变体的项目（本机构建时）
- commit: 本次提交

### 2026-10-21 tools/sync_upstream — AI 合并时差点改掉平台基础镜像约束
- 现象: golang 首次状态比对同步中，Agent 把 update.sh 的 `debian_version` 从 forky 改成 trixie（理由"对齐上游 variants"），且自述无法实测构建。
- 根因: 任务提示词只让 Agent 读 docs/02，"Debian 统一 forky"（约束 7）在 docs/01；TASK_RULES 也未含平台硬约束。Agent 的自由判断边界没有显式护栏。
- 修复: TASK_RULES 第 3 条补"基础镜像版本是 loong64 平台硬约束，Debian 一律 forky，不随上游 variants 变化"；Agent 提示词增加"读 docs/01 的关键约束"。本次 trixie 改动已回滚，其余合并（GOARM、binutils-gold、COPY --link）保留。
- 适用范围: tools/sync_upstream（所有项目）
- commit: 本次提交

### 2026-10-21 tools/sync_upstream — 快照校验把运行窗口内的并行编辑判为越界
- 现象: 同步运行期间并行修改 docs/01、docs/02，脚本退出码 1 报"越界修改"，Agent 合并成果虽通过全部实质校验但未记录 HEAD。
- 根因: 快照机制设计如此——启动时拍快照，窗口内所有新变化都算"本次同步引入"，无法区分是 Agent 改的还是并行的人改的。
- 修复: 不改机制（宁可误报也不放过 Agent 越界）；使用约定写入 docs/02 注意——运行期间不要编辑仓库文件；失败后人工补 record_head 或重跑。
- 适用范围: 工具使用
- 本次提交

### 2026-09-21 ci — 定时流水线在 Actions 列表中难以辨识
- 现象: 多个项目定时流水线混在一起，无法快速定位。
- 根因: workflow name 未按项目分组。
- 修复: 定时流水线统一加 `Build/` 前缀（先用 `Build:` 后改 `/`，因 Actions 分组特性）。
- 适用范围: CI
- commit: `9d17102`, `0ab22c6`

### 2026-09-21 library/alpine — minirootfs 下载 404
- 现象: update.sh 下载 minirootfs 返回 404。
- 根因: Alpine 下载站目录段用的是 minor 版本（`v3.24/`），脚本曾用 full version / `latest-stable` 拼 URL，连续修正 4 次才对。
- 修复: URL 路径用 minor version：`https://cz.alpinelinux.org/alpine/v{minor}/releases/loongarch64/alpine-minirootfs-{version}-loongarch64.tar.gz`。
- 适用范围: library/alpine
- commit: `c70f0e0`, `dc6aeec`, `1ee7b60`, `ea02825`

### 2026-09-21 library/erlang — 模板渲染方案废弃
- 现象: 按模板流程维护 erlang 成本高（上游 6 个主版本各自独立 Dockerfile，差异大）。
- 根因: 上游本身就是"每版本一目录"的成品 Dockerfile，本地再模板化是重复劳动。
- 修复: 改为 update.sh 直接下载上游 Dockerfile + sed 替换基础镜像版本（24-25 bullseye / 26-27 bookworm / 28-29 forky）；apply-templates.sh 为空操作。
- 适用范围: library/erlang
- commit: `4445a21`

### 2026-08-06 library/debian — apply-templates.sh jq 语法错误
- 现象: 脚本执行中途报 jq 解析错误。
- 根因: 构造的 jq 字符串缺少闭合引号。
- 修复: 补全引号。
- 适用范围: library/debian
- commit: `79ca4ad`

### 2026-08-05 全局 — 模板 FROM 写死 registry 前缀
- 现象: 模板内 FROM 带 `lcr.loongnix.cn/` 前缀，与上游 diff 噪音大，换 registry 需改所有模板。
- 根因: 早期把 registry 硬编码进模板。
- 修复: registry 提取到根 config.yml；模板 FROM 回归上游通用形式，推送时由 build.py 拼前缀。
- 适用范围: 所有项目
- commit: `313637c`

### 2026-08-05 library/golang — build.py 找不到 Dockerfile
- 现象: 构建时提示 Dockerfile 不存在，跳过变体。
- 根因: apply-templates.sh 生成的变体目录名与 config.yml `variants[].name` 不一致。
- 修复: 目录名统一为 `debian`。
- 适用范围: library/golang（同类问题适用所有项目）
- commit: `5f78920`

### 2026-08-05 library/php — 7 变体模板重构
- 现象: 单模板 + blocks/ 目录维护 7 个变体困难。
- 根因: 上游 Dockerfile-linux.template 的条件逻辑被整体搬进本地 blocks/，sed 无法可靠渲染。
- 修复: 拆分为 7 个独立完整模板，删除 blocks/ 目录。
- 适用范围: library/php
- commit: `7c91ae7`

### 2026-08-04 library/php — loongarch64 fiber 支持缺失
- 现象: PHP 在 loong64 上编译/运行时 fiber 相关符号缺失。
- 根因: 上游 fiber 实现依赖 x86/AArch64 汇编，loong64 无对应文件。
- 修复: 预下载 `jump_loongarch64_sysv_elf_gas.S` / `make_loongarch64_sysv_elf_gas.S` 到 template/，apply 时 COPY 进构建目录（后续又修正为不依赖上游 patch 文件的方式）。
- 适用范围: library/php（PHP 8.2）
- commit: `ecc12fb`, `6c6b20b`

### 2026-08-04 library/php — Alpine loong64 swapcontext 链接错误
- 现象: Alpine 变体链接阶段报 swapcontext 未定义。
- 根因: musl 不提供 swapcontext，PHP fiber 依赖它。
- 修复: Alpine loong64 构建时安装 `libucontext-dev` 并设置 LIBS。
- 适用范围: library/php（Alpine 8.2/8.3）
- commit: `176fde0`

### 2026-08-04 library/php — loong64 不支持 pcre JIT
- 现象: PHP 在 loong64 上启用 pcre-jit 编译/运行失败。
- 根因: bundled pcre 的 JIT 不支持 loongarch64。
- 修复: 模板中按 `gnuArch` 判断，loongarch64 时加 `--without-pcre-jit`。
- 适用范围: library/php（所有变体）
- commit: `1f065a6`

### 2026-08-04 library/php — 上游 patch 文件依赖导致构建失败
- 现象: 依赖上游 patch 文件的方案在构建环境中失败。
- 根因: patch 文件未随构建上下文提供。
- 修复: 改为直接内联修改 + 汇编文件随 template 分发。
- 适用范围: library/php
- commit: `6c6b20b`

### 2026-08-04 通用 — apply-templates.sh 相对路径不一致
- 现象: 手动运行正常，被 build.py 调用时报文件找不到。
- 根因: 脚本未先 cd 到自身目录，依赖调用方 cwd。
- 修复: 脚本开头统一 `cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"`。
- 适用范围: 所有项目的 template/*.sh
- commit: `d9dd59a`

### 2026-08-04 通用 — sed 替换破坏上游条件逻辑
- 现象: Alpine Dockerfile 渲染后 is_alpine 判断失效。
- 根因: `from` 变量被过早替换，模板条件分支读不到原始值。
- 修复: 保留原变量供条件判断，或在 update.sh 预计算整块文本（{BLOCK_*}）。
- 适用范围: 所有项目
- commit: `2363ef7`

### 2026-08-04 library/node — Alpine loong64 源码编译失败（未解决）
- 现象: Alpine 变体从源码编译 Node.js 失败。
- 根因: loong64 无 musl 预编译二进制（unofficial-builds 只有 glibc），源码编译待排查。
- 修复: 暂无；config.yml 中已移除 alpine 变体（当前仅 debian + debian-slim）。
- 适用范围: library/node
- commit: `bf3c455`（迁移时状态）

### 2026-08-03 library/alpine — 脚本执行权限缺失
- 现象: build.py 调用 update.sh 报 Permission denied。
- 根因: 新建 .sh 未 chmod +x。
- 修复: 补执行权限（build.py 对 get_versions.sh 有自动 chmod，template/ 下脚本需自行保证）。
- 适用范围: 所有新建脚本
- commit: `acfe73f`

### 2026-08-04 ci — pull-request.yml 使用不存在的 replace() 函数
- 现象: workflow 运行报表达式错误。
- 根因: GitHub Actions 表达式没有字符串替换函数。
- 修复: 在 shell 里做 `library::alpine` → `library/alpine` 的转换。
- 适用范围: CI
- commit: `386a672`

### 2026-10-28 library/rabbitmq — alpine 模板 case 架构名写错（loong64 → loongarch64）
- 现象: alpine 模板 case 关键字 `loong64)` 永不命中，`apk --print-arch` 实际输出 `loongarch64`，会掉进 `*)` 报 unsupported arch（预防性修复，尚未构建到此处）。
- 根因: 本仓库 alpine 是 loongarch64 移植树，apk 架构名为 `loongarch64`；官方 Alpine loong64 树才是 `loong64`。Debian 的 dpkg 架构名仍为 `loong64`（golang 模板即按此区分）。
- 修复: Dockerfile-alpine.template 的 case 改为 `loongarch64)`；debian 模板不动。
- 适用范围: library/rabbitmq；凡以 `apk --print-arch` 判断架构的项目同理
- commit: 本次提交

### 2026-10-30 library/postgres — update.sh 取元数据时 curl 报 23 退出
- 现象: update.sh 开头即 `curl: (23) Failure writing output to destination`，退出码 1，无任何输出。
- 根因: `curl | gawk '{print $2; exit}'` 中 awk 的 `exit` 提前断管，curl 写不进去报 23；`set -o pipefail` + `set -e` 使脚本随即退出。
- 修复: 先 `release="$(curl -fsSL ...)"` 取回内容，再用 here-string 喂给 awk 解析。
- 适用范围: 所有 template/*.sh（pipefail 且管道中有提前 exit 的消费者）
- commit: 本次提交

### 2026-10-30 通用 — {major_version} 对两段式版本号（a.b）失效
- 现象: dry-run 打出 `-t library/postgres:18.6` 两次、缺 `18` tag。
- 根因: build.py 的 compute_version_vars 只认 `a.b.c`，`18.6` 落入兜底分支，三个变量全等于原串。
- 修复: 正则放宽为 `^(\d+)\.(\d+)(?:\.(\d+))?$`，两段式 → major=首段、minor=原串，docs/01 同步。实测三段式输出不变，erlang `29.1` 新增 `29`。
- 适用范围: 所有项目（使用 {major_version} 且版本为两段式时）
- commit: 本次提交

### 2026-10-28 library/rabbitmq — 最终镜像缺 libatomic.so.1，beam.smp 无法启动
- 现象: debian 变体最终阶段 `erl` 冒烟测试报 `libatomic.so.1: cannot open shared object file`。
- 根因: loong64 的 Erlang 链接 libatomic；构建阶段装 build-essential 时连带装上，最终镜像是干净 debian:forky 故缺失。上游 amd64/arm64 不链接 libatomic。
- 修复: 最终阶段第一个 RUN 顶部 apt 安装 `libatomic1`。alpine 变体 scanelf 自动扫出 runDeps，无需处理。
- 适用范围: library/rabbitmq（其他项目最终镜像基础含 build-essential 链或 buildpack-deps，不受影响）
- commit: 本次提交

### 2026-11-03 library/eclipse-temurin — 源码编译成功后 cp 到 /opt/java/openjdk 失败
- 现象: `make images` 成功后 `cp -a build/*/images/jdk /opt/java/openjdk` 报 `No such file or directory`，builder 阶段 exit 1（编译约 64 分钟后才暴露）。
- 根因: builder 阶段从未创建 `/opt/java`——`--prefix` 只是 configure 参数，不建目录；`cp` 到不存在的路径要求父目录已存在。
- 修复: 两个模板在 `cp` 前加 `mkdir -p /opt/java;`（运行时阶段 `COPY --from` 自建路径，不受影响）。
- 适用范围: library/eclipse-temurin；多阶段构建里凡 `cp`/`install` 到 configure --prefix 指向的路径都需先 mkdir -p
- commit: 本次提交

### 2026-11-03 library/eclipse-temurin — JDK8 被 gcc 16 拦在两处（-Werror、C23 空括号语义）
- 现象: JDK8 构建两次失败：先在 hotspot 报 `-Werror=nonnull`（'this' 指针为 null），加 flag 后又在 `jni_util.c` 报 `void(void)` 声明冲突。
- 根因: gcc 16 与 JDK8 老代码的代差，与 LoongArch 无关——hotspot 硬编码 `-Werror` 且 JDK8 configure 不认关闭选项；gcc 14 起默认 C23，空括号 `f()` 读作 `(void)`，与 K&R 风格声明冲突。
- 修复: JDK8 分支 configure 加 `--with-extra-cxxflags=-Wno-error` 与 `--with-extra-cflags="... -std=gnu17 -fpermissive"`（注意 extra-cflags 重复传是覆盖不是追加，`PNG_LOONGARCH_LSX_OPT` 必须与新 flag 写在同一处）。
- 适用范围: library/eclipse-temurin（仅 JDK8，JDK21 渲染实测未变）；老 JDK 配新 gcc 常用 `-std=gnu17` 回退
- commit: 本次提交

### 2026-11-03 library/eclipse-temurin — JDK8 构建产物目录名不是 images/jdk
- 现象: `make images` 成功后 `cp -a build/*/images/jdk` 报 `No such file or directory`。
- 根因: 产物子目录名由 `spec.gmk` 的 `JDK_IMAGE_SUBDIR` 决定：JDK8 是 `j2sdk-image`，JDK9+ 才是 `jdk`；模板写死了 `jdk`。
- 修复: 模板改为 `cp -a build/*/images/{JDK_IMAGE_SUBDIR}`，apply-templates.sh 按 `V_MAJOR >= 9` 取值；实测 8 → `j2sdk-image`、21 → `jdk`。
- 适用范围: library/eclipse-temurin；凡按 OpenJDK 版本分支的脚本，输出目录名要在 8 / 9+ 之间分别处理（`j2re-image`、bundle 目录同理）
- commit: 本次提交

### 2026-11-03 library/eclipse-temurin — JDK8 alpine 变体缺 musl 没有的 glibc 专属符号
- 现象: JDK8+alpine 在 hotspot 预编译头阶段报 C++ 硬错误（`-fpermissive` 对 C++ 无效）：`'isnanf' was not declared`、`'::lseek64'/'::ftruncate64' has not been declared`；debian 同代码通过。
- 根因: musl 不提供 glibc 专属的 64 位文件函数与 `isnanf`。JDK9+ 上游做过 musl 适配，JDK8 没有。
- 修复: 仅 alpine 变体给 configure 追加 `-D_LARGEFILE64_SOURCE`（开出 lseek64/ftruncate64/stat64/open64，只加 `-D_GNU_SOURCE` 不够）与 `-Disnanf=isnan`。
- 适用范围: library/eclipse-temurin（仅 JDK8+alpine；JDK8+debian 不需要，JDK21 上游已适配）；老 OpenJDK 上 musl 要补 glibc 专属符号
- commit: 本次提交

### 2026-11-03 library/eclipse-temurin — JDK8 版本串多出 `-internal`，与官方不符
- 现象: debian 变体构建成功，但 `java -version` 输出 `1.8.0_504-internal`，官方 Adoptium 是 `1.8.0_504`。
- 根因: `spec.gmk` 默认 `MILESTONE:=internal` 拼进 RELEASE；`--with-milestone=` 传空会被重置回 `internal`，空值无效。
- 修复: JDK8 分支加 `--with-milestone=fcs`，此时 `RELEASE=$(JDK_VERSION)`，实测版本串变为 `1.8.0_504-b01`。
- 适用范围: library/eclipse-temurin（仅 JDK8；JDK9+ 走 `--with-version-*` 那套，无此问题）
- commit: 本次提交

### 2026-11-03 通用 — bash 未加引号的 heredoc 会把行尾反斜杠当续行符
- 现象: 块生成从 `<< 'EOF'` 改成 `<< EOF`（想展开变量）后报 `syntax error near unexpected token 'else'`，报错行距离改动处很远。
- 根因: 未加引号的 heredoc 同时处理转义，行尾 `\` 与下一行拼接，吞掉 `EOF` 终止符，heredoc 一直吞到下一个 EOF，中间的 `fi`/`else` 全成了字符串。
- 修复: 保持 `<< 'EOF'`，变量改用 `@PLACEHOLDER@` + sed 注入（与该文件既有 `@BUILD@` 写法一致）。
- 适用范围: 所有 shell 脚本；内容含行尾 `\` 的 heredoc 必须加引号
- commit: 本次提交

### 2026-11-05 library/eclipse-temurin — JDK8 alpine 编译期连环缺符号/头（musl 差异）
- 现象: JDK8+alpine 依次报四类错，debian 同版本全过：`__SIGRTMAX` 未声明/不是常量、libsctp 的 `#warning` 被 `-Werror` 升级成 error、缺 `gnu/libc-version.h` 与 `dlvsym`、缺 `execinfo.h`（另有早前已修的 `SIGCLD`、`isnanf`）。
- 根因: musl 与 glibc/BSD 的接口差——`SIGRTMAX` 是函数调用而非编译期常量；musl 头文件的 `#warning` 撞上 libsctp 单独的 `-Werror`；`gnu/libc-version.h`、`dlvsym`、`execinfo.h` 是 glibc 专属（Alpine 无 libexecinfo 包）。
- 修复（只作用于 alpine，`apply-templates.sh` 的 `musl_flags` / `BLOCK_MUSL_STUB`）: `-D__SIGRTMAX=64`、`-Wno-error=cpp`、`-DSIGCLD=SIGCHLD`、`-D_LARGEFILE64_SOURCE`、`-Disnanf=isnan`；三个 stub 头放 `/tmp/musl-stubs`——`execinfo.h` 给 `static inline` 空实现（必须写在头里，单独编 .o 不会被链接进 libawt_xawt）；`gnu/libc-version.h` 给 `gnu_get_libc_version/release`；`dlfcn.h` 用 `#include_next` 转发后补 `static inline dlvsym`（忽略版本直接 `dlsym`）。
- 适用范围: library/eclipse-temurin（仅 JDK8+alpine；JDK21 上游已做 musl 适配）；musl 上 `-D` 只解决宏缺失，「非常量」「缺头」「缺链接符号」要分别用常量宏、stub 头、`static inline`
- commit: 本次提交

### 2026-11-05 通用 — busybox sed 不保持 -f/-e 顺序，把 OpenJDK 压缩过的文件列表还原错
- 现象: JDK8+alpine 编 `BUILD_TOOLS` 报 `javac: file not found: .../sun/awt/org/xml/generator/WrapperGenerator.java`（该路径全树零命中，真实文件在 `sun/awt/X11/`）；debian 同编 165 个文件却成功。
- 根因: OpenJDK 的 decompress_paths 用 `sed -f uncompress.sed -e ...`。GNU sed 按命令行顺序执行（`-f` 先，安全），busybox sed 不保序、先跑 `-e`，把解压后的 `X11` 又替换成 `org/xml`。实测同一输入：GNU 得 `X11`，busybox 得 `org/xml`。
- 修复: alpine 模板 `apk add sed` 装 GNU sed（在 `bash configure` 之前，configure 检测到的 `SED` 即 GNU sed）。
- 适用范围: 所有用 Alpine 且依赖 GNU sed 顺序语义的构建；busybox 的 sed/awk 等不能默认与 GNU 等价，判据是同一输入的实际输出
- commit: 本次提交

### 2026-11-05 library/eclipse-temurin — JDK8 zero 变体两处运行时挂（编译全过才暴露）
- 现象: 编译、`cp` 都成功后，stage-1 的 `javac -version` 先报 `Error loading shared library libjvm.so`，修掉后又崩在 `os_linux_zero.cpp:262 ShouldNotCall()`（VM 已启动、Heap 已分配后）。
- 根因: ① `libjava.so` 的 RUNPATH 是 `$ORIGIN`，`libjvm.so` 却在 `server/` 子目录，musl 找不到（glibc 靠 SONAME 复用能过）；② musl 的 `confstr(_CS_GNU_LIBPTHREAD_VERSION)` 返回 0，被当成 LinuxThreads，而 zero 是唯一把 FPU 控制函数写成 `ShouldNotCallThis()` 的架构（其余架构都是 `return 0;`/空函数）。
- 修复（两个模板都改）: ① `cp` 后给 arch 目录软链 `libjvm.so`（用 `if` 判断而非 `[ ] &&`，否则 `set -e` 下条件为假会中断）；② 把 zero 的 `get_fpu_control_word` 改 `return 0;`、`set_fpu_control_word` 改空函数体，与其余架构一致。
- 适用范围: library/eclipse-temurin（两个变体都改，debian 不触发但保持一致）；遇 `ShouldNotCall()` 先看同函数在其他架构的实现，多半是该架构漏了适配
- commit: 本次提交

### 2026-11-05 library/eclipse-temurin — get_versions.sh 报出的版本 update.sh 落不了库
- 现象: `get_versions.sh` 输出 `8.0.512`，`update.sh 8.0.512` 却 exit 1，整条流水线中断，versions.json 拿不到新版本。
- 根因: 两脚本判据不同源——get_versions 只读 Adoptium API 元数据，update.sh 要求源码包/sha256 真能下载，上游存在「tag 已建、源码包未上传」的中间状态（8u512 源码包 404）；且 update.sh 用传入版本去查「该线最新 GA」，查的压根不是同一个版本。附带发现：JSON 写入用 `=` 整体替换，会抹掉条目里别处写入的字段。
- 修复: 新增 `template/version_lib.sh` 作唯一判据（GA 元数据 + 源码包可下载 + sha256 合法，三条都验证），两个脚本都 source 它；update.sh 按传入版本反查 release_name，验不过明确报错（不再回退兜底）；写入改 `+=` 真合并。
- 适用范围: library/eclipse-temurin；「发现版本」与「获取版本元数据」必须共用同一个判据函数；JSON 合并用 `+=` 而非 `=`
- commit: 本次提交

### 2026-12-10 library/alpine — get_versions.sh 取到日期型版本号
- 现象: `get_versions.sh` 输出 `20261128`（而非 `3.25.0`），后续 update.sh 按 a.b.c 校验失败。
- 根因: 正则 `minirootfs-\K[\d\.]+` 只排除非数字/点字符，日期型 `alpine-minirootfs-20261128-loongarch64.tar.gz` 全是数字，照样被匹配；`sort -V` 下 `20261128` 又排在 `3.25.0` 之后，`tail -1` 就选中了它。
- 修复: 正则收紧为 `minirootfs-\K\d+\.\d+\.\d+(?=-loongarch64\.tar\.gz)`，只认 x.y.z；rc 后缀（`3.25.0_rc1`）因 lookahead 后紧跟 `_rc` 也不会被截成半截。
- 适用范围: library/alpine；「从下载目录页抓版本号」的脚本，字符类 `[0-9.]+` 拿不到 x.y.z 语义，必须写成 `\d+\.\d+\.\d+` 并用 lookahead 锚定文件名结尾
- commit: 本次提交

### 2026-12-21 ci — 构建解析基础镜像报 no match for platform in manifest
- 现象: `docker buildx build` 解析 `docker.io/library/buildpack-deps:forky` 报 `failed to resolve source metadata ... no match for platform in manifest: not found`；daemon.json 已配 registry-mirrors 指向 lcr.loongnix.cn，看似无效。
- 根因: registry-mirrors 只作用于 dockerd 自身拉取路径（docker pull 等）；`loongson` builder 是 docker-container driver，独立 buildkitd 只读自己的 buildkitd.toml（原先无 [registry] 段），FROM 直连 docker.io，官方镜像 manifest 无 linux/loong64。
- 修复: buildkitd.toml 加 `[registry."docker.io"] mirrors = ["https://lcr.loongnix.cn"]`（lcr 的 library/ 路径布局与 docker.io mirror 语义一致）；`docker buildx rm --keep-state` + 同名 `create --buildkitd-config` 重建 builder（配置落盘 ~/.config/buildkit/buildkitd.toml），state 卷 `buildx_buildkit_loongson0_state` 复用、45GB 缓存无损；实测 FROM 解析到的 digest 与 lcr manifest 一致。
- 适用范围: CI；docker-container driver 的 registry 配置不走 daemon.json，mirror/registry 变更都要落到 buildkitd.toml，builder 重建必须带 --buildkitd-config
- commit: 本次提交


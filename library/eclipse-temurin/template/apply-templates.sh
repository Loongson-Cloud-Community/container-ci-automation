#!/usr/bin/env bash
# library/eclipse-temurin/template/apply-templates.sh
# 接收版本号，读取 versions.json：
#   1. 按主版本预计算 {BLOCK_*} 条件块（上游 docker_templates/*.j2 的 if 分支）
#   2. sed 替换普通占位符，awk 注入块内容（独占一行的 {BLOCK_*} → 块文件内容，空块整行移除）
#   3. 输出 dockerfiles/{version}/{debian,alpine}/（Dockerfile + entrypoint.sh + adoptium-gpg.asc）
set -Eeuo pipefail

VERSION="${1:-}"

if [[ -z "$VERSION" ]]; then
    echo "Usage: $0 <version>"
    echo "Example: $0 21.0.13"
    exit 1
fi
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"
BLOCKS_DIR="$(mktemp -d)"
trap 'rm -rf "$BLOCKS_DIR"' EXIT

if [[ ! -f "$SCRIPT_DIR/versions.json" ]]; then
    echo "ERROR: versions.json not found. Run update.sh first."
    exit 1
fi

entry="$(jq -r --arg v "$VERSION" '.[$v] // empty' "$SCRIPT_DIR/versions.json")"
if [[ -z "$entry" ]]; then
    echo "ERROR: Version $VERSION not found in versions.json"
    exit 1
fi

V_VERSION="$(jq -r '.version' <<<"$entry")"
V_MAJOR="$(jq -r '.major' <<<"$entry")"
V_JAVA_VERSION="$(jq -r '.java_version' <<<"$entry")"
V_DEBIAN="$(jq -r '.debian_version' <<<"$entry")"
V_ALPINE="$(jq -r '.alpine_version' <<<"$entry")"
V_SOURCE_URL="$(jq -r '.source_url' <<<"$entry")"

# 构建产物目录名按主版本不同（spec.gmk 的 JDK_IMAGE_SUBDIR）：
#   JDK8 → images/j2sdk-image；JDK9+ → images/jdk
if ((V_MAJOR >= 9)); then
    V_JDK_IMAGE_SUBDIR="jdk"
else
    V_JDK_IMAGE_SUBDIR="j2sdk-image"
fi

echo "Generating Dockerfiles for eclipse-temurin $V_VERSION (major=$V_MAJOR, JAVA_VERSION=$V_JAVA_VERSION)" >&2

# === 初始化所有块为空（条件不命中的块渲染为空，占位符行整行移除） ===
ALL_BLOCKS="BLOCK_CONFIGURE_EXTRA BLOCK_BINUTILS BLOCK_DEB_CURL BLOCK_DEB_FETCH_PKGS BLOCK_ALP_GNUPG \
BLOCK_LDSHARE BLOCK_VERIFY BLOCK_CMD BLOCK_MUSL_STUB"

init_blocks() {
    local variant="$1" dir="$BLOCKS_DIR/$1"
    mkdir -p "$dir"
    local b
    for b in $ALL_BLOCKS; do
        : > "$dir/$b.txt"
    done

    # --- 两变体共用 ---
    # configure 的版本相关参数按主版本分支：
    #   JDK9+ : --disable-warnings-as-errors 关掉 -Werror（gcc 16 会报新警告）；
    #           --with-version-pre / --with-version-build / --without-version-opt
    #           清掉默认的 `21.0.13-internal-adhoc.<user>.<dir>` 版本串（官方是 21.0.13+9）
    #   JDK8  : 老 configure 不认 --disable-warnings-as-errors；版本串改由
    #           --with-build-number 决定（设了它才不会拼 username_builddate 后缀）。
    #           gcc 16 对 JDK8 老 C 代码有三处不兼容，分别用 flag 关掉（实测 gcc 16.2.0）：
    #             -std=gnu17     : C23 把 `void f();` 的空括号读作 (void)，与带参定义
    #                              冲突（jni_util.c:687 conflicting types）；退回 gnu17 恢复旧语义
    #             -fpermissive    : gcc 14+ 把隐式函数声明等默认升为 error，降回 warning
    #             -Wno-error      : hotspot 的 gcc.make 硬编码 WARNINGS_ARE_ERRORS=-Werror，
    #                              而 vm.make 里 `CFLAGS += $(EXTRA_CXXFLAGS)` 排在
    #                              `CFLAGS += $(CFLAGS_WARN/BYFILE)` 之后，后置的 -Wno-error
    #                              覆盖生效（对应 JDK9+ 的 --disable-warnings-as-errors）
    #           注意 --with-extra-cflags 重复传是覆盖不是追加，故 PNG_LOONGARCH_LSX_OPT
    #           必须与上面这些写在同一处（已从模板公共段移入本块）。
    if ((V_MAJOR >= 9)); then
        local build_no="${V_JAVA_VERSION##*+}"
        build_no="${build_no%%[!0-9]*}"
        if [[ -z "$build_no" ]]; then build_no=0; fi
        cat > "$dir/BLOCK_CONFIGURE_EXTRA.txt" << 'EOF'
        --with-extra-cflags="-DPNG_LOONGARCH_LSX_OPT=0" \
        --disable-warnings-as-errors \
        --with-version-pre= \
        --with-version-build=@BUILD@ \
        --without-version-opt \
EOF
        sed -i "s|@BUILD@|$build_no|" "$dir/BLOCK_CONFIGURE_EXTRA.txt"
    else
        local build_no8="${V_JAVA_VERSION##*-}"
        # alpine 是 musl，缺 glibc 专属的 64 位文件函数与 isnanf（glibc 自带故 debian 不需要）：
        #   -D_LARGEFILE64_SOURCE : 开出 lseek64/ftruncate64/stat64/open64（只加 -D_GNU_SOURCE 不够，实测 A_FAIL）
        #   -Disnanf=isnan        : musl 的 math.h 无 isnanf（实测 T9_FAIL），改用同语义的 isnan
        #   -DSIGCLD=SIGCHLD      : musl 无 System V 的 SIGCLD 别名，jvm_linux.cpp:157 裸用会挂
        #                          （os_posix.cpp 有 #ifdef 保护故不受影响；实测宏 PASS）
        #   -D__SIGRTMAX=64       : musl 的 SIGRTMAX 是函数调用 (__libc_current_sigrtmax()) 而非
        #                          编译期常量，linux_close.c:62 / NativeThread.c:39 的
        #                          `static int = (__SIGRTMAX - 2)` 报 initializer not constant。
        #                          glibc 里 __SIGRTMAX 本就是常量 64，实测与 musl 运行时值 MATCH，
        #                          sigaction(62) 注册成功；__SIGRTMIN 全树 0 处使用故不加
        #   -Wno-error=cpp         : musl 的 sys/signal.h、sys/poll.h 顶部有
        #                          `#warning redirecting incorrect #include ... to <signal.h>`，
        #                          而 NioLibraries.gmk:173 给 libsctp 单独加了 -Werror
        #                          (SCTP_WERROR)，#warning 被升级成 error 挂在 SctpNet.o。
        #                          实测 -Wno-error=cpp 顺序不敏感（在 -Werror 前后都生效），
        #                          且不影响 -Werror=implicit-function-declaration 等其他类别。
        #   -I/tmp/musl-stubs     : XToolkit.c 在 #ifdef __linux__ 下 include <execinfo.h>，
        #                          musl 无此头且 Alpine 无 libexecinfo 包，见 BLOCK_MUSL_STUB
        # 实测组合对正常 C++ 编译无副作用（G_PASS）
        local musl_flags=""
        if [[ "$variant" == "alpine" ]]; then
            musl_flags=" -D_LARGEFILE64_SOURCE -Disnanf=isnan -DSIGCLD=SIGCHLD -D__SIGRTMAX=64 -Wno-error=cpp -I/tmp/musl-stubs"
        fi
        # 注意保持 << 'EOF'（加引号）：不加引号时 heredoc 会把行尾 \` 当续行符，
        # 使 EOF 被吞进内容、heredoc 无法终止（实测 syntax error near `else'）
        cat > "$dir/BLOCK_CONFIGURE_EXTRA.txt" << 'EOF'
        --with-extra-cflags="-DPNG_LOONGARCH_LSX_OPT=0 -std=gnu17 -fpermissive@MUSL@" \
        --with-build-number=@BUILD@ \
        --with-milestone=fcs \
        --with-extra-cxxflags="-Wno-error@MUSL@" \
EOF
        sed -i \
            -e "s|@BUILD@|$build_no8|" \
            -e "s|@MUSL@|$musl_flags|" \
            "$dir/BLOCK_CONFIGURE_EXTRA.txt"
    fi

    # alpine + JDK8 才需要 musl 的 stub 头（JDK21 上游已不依赖，两变体实测都能过）
    # 1) execinfo.h: XToolkit.c:799 在 #ifdef __linux__ 里 include 并调用 backtrace()/
    #    backtrace_symbols()，musl 无此头、Alpine 也无 libexecinfo 包（apk add 实测失败）。
    #    该函数 print_stack 全树无调用方（纯死代码），故给 static inline 空实现即可：
    #    写在头文件里而不是单独编 .o——.o 不会被链接进 libawt_xawt，会变成 undefined reference。
    # 2) gnu/libc-version.h: os_linux.cpp:98 无条件 include，且 :607 调用
    #    gnu_get_libc_version()/gnu_get_libc_release()——这不是死代码：musl 的
    #    confstr(_CS_GNU_LIBC_VERSION) 实测返回 0，必然走 else 分支在运行时调用它们。
    #    musl 既无该头也无该符号（nm -D 实测无导出），故一并给 static inline 实现。
    #    返回 "musl"/"" 拼出 "glibc musl "，不会与 :621 的 "glibc 2.3.2" 判断相等（安全）。
    # 3) dlfcn.h: os_linux.cpp:3005/3015 调用 dlvsym(handle,name,ver) 做 libnuma 符号版本
    #    查找，dlvsym 是 glibc 专属（musl 只有 dlsym，nm 实测无该导出），全树仅此 2 处。
    #    用 #include_next 转发到真 dlfcn.h 再补一个 static inline dlvsym（忽略版本直接 dlsym），
    #    编译+链接+运行实测通过，且 dlopen/dlsym/dlclose 原生符号不受影响。
    #    不用 -D'dlvsym(a,b,c)=dlsym(a,b)' 函数式宏：括号在 make→shell 传递时有语法风险。
    if ((V_MAJOR < 9)) && [[ "$variant" == "alpine" ]]; then
        cat > "$dir/BLOCK_MUSL_STUB.txt" << 'EOF'
RUN set -eux; \
    mkdir -p /tmp/musl-stubs/gnu; \
    printf '%s\n' \
        '#ifndef EXECINFO_H' \
        '#define EXECINFO_H' \
        '#include <stddef.h>' \
        '#ifdef __cplusplus' \
        'extern "C" {' \
        '#endif' \
        'static inline int backtrace(void **buffer, int size) { (void)buffer; (void)size; return 0; }' \
        'static inline char **backtrace_symbols(void *const *buffer, int size) { (void)buffer; (void)size; return NULL; }' \
        '#ifdef __cplusplus' \
        '}' \
        '#endif' \
        '#endif' \
        > /tmp/musl-stubs/execinfo.h; \
    printf '%s\n' \
        '#ifndef _GNU_LIBC_VERSION_H' \
        '#define _GNU_LIBC_VERSION_H 1' \
        'static inline const char *gnu_get_libc_version(void) { return "musl"; }' \
        'static inline const char *gnu_get_libc_release(void) { return ""; }' \
        '#endif' \
        > /tmp/musl-stubs/gnu/libc-version.h; \
    printf '%s\n' \
        '#ifndef DLFCN_MUSL_WRAP_H' \
        '#define DLFCN_MUSL_WRAP_H' \
        '#include_next <dlfcn.h>' \
        '#ifdef __cplusplus' \
        'extern "C" {' \
        '#endif' \
        'static inline void *dlvsym(void *handle, const char *name, const char *version) {' \
        '  (void)version; return dlsym(handle, name);' \
        '}' \
        '#ifdef __cplusplus' \
        '}' \
        '#endif' \
        '#endif' \
        > /tmp/musl-stubs/dlfcn.h
EOF
    fi

    # binutils：jlink --strip-debug 需要 objcopy（JDK 13+）
    if ((V_MAJOR >= 13)); then
        cat > "$dir/BLOCK_BINUTILS.txt" << 'EOF'
        # jlink --strip-debug on 13+ needs objcopy: https://github.com/docker-library/openjdk/issues/351
        # Error: java.io.IOException: Cannot run program "objcopy": error=2, No such file or directory
        binutils \
EOF
    fi

    # 安装校验：11+ 用 --version 并校验 file.encoding，8 用 -version
    if ((V_MAJOR >= 11)); then
        cat > "$dir/BLOCK_VERIFY.txt" << 'EOF'
RUN set -eux; \
    echo "Verifying install ..."; \
    fileEncoding="$(echo 'System.out.println(System.getProperty("file.encoding"))' | jshell -s -)"; [ "$fileEncoding" = 'UTF-8' ]; rm -rf ~/.java; \
    echo "javac --version"; javac --version; \
    echo "java --version"; java --version; \
    echo "Complete."
EOF
    else
        cat > "$dir/BLOCK_VERIFY.txt" << 'EOF'
RUN set -eux; \
    echo "Verifying install ..."; \
    echo "javac -version"; javac -version; \
    echo "java -version"; java -version; \
    echo "Complete."
EOF
    fi

    # 11+ 默认进入 jshell
    if ((V_MAJOR >= 11)); then
        cat > "$dir/BLOCK_CMD.txt" << 'EOF'

CMD ["jshell"]
EOF
    fi

    if [[ "$variant" == "debian" ]]; then
        # ldconfig 之后：11+ 预生成 CDS 归档（java -Xshare:dump），8 仅 ldconfig
        if ((V_MAJOR >= 11)); then
            cat > "$dir/BLOCK_LDSHARE.txt" << 'EOF'
    ldconfig; \
    # https://github.com/docker-library/openjdk/issues/212#issuecomment-420979840
    # https://openjdk.java.net/jeps/341
    java -Xshare:dump;
EOF
        else
            cat > "$dir/BLOCK_LDSHARE.txt" << 'EOF'
    ldconfig;
EOF
        fi

        # curl 仅 22 以前（上游历史原因，见 adoptium/containers#255）
        if ((V_MAJOR < 22)); then
            cat > "$dir/BLOCK_DEB_CURL.txt" << 'EOF'
        # curl required for historical reasons, see https://github.com/adoptium/containers/issues/255
        curl \
EOF
        fi

        # wget + gnupg 在首段安装（25 起上游改为下载前临时安装，最终镜像里没有）
        if ((V_MAJOR < 25)); then
            cat > "$dir/BLOCK_DEB_FETCH_PKGS.txt" << 'EOF'
        wget \
        # gnupg required to verify the signature
        gnupg \
EOF
        fi
    else
        # alpine 上游不做 find/ldconfig/CDS 预热，故无 BLOCK_LDSHARE
        # gnupg 在首段安装（25 起上游改为下载前临时安装，最终镜像里没有）
        if ((V_MAJOR < 25)); then
            cat > "$dir/BLOCK_ALP_GNUPG.txt" << 'EOF'
        # gnupg required to verify the signature
        gnupg \
EOF
        fi
    fi
}

# === awk 块注入: 模板中独占一行的 {BLOCK_*} → 块文件内容（空块则整行移除） ===
replace_blocks() {
    awk -v bdir="$3" '
    {
        line = $0
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", line)
        if (line ~ /^\{[A-Z0-9_]+\}$/) {
            name = line
            gsub(/[{}]/, "", name)
            fname = bdir "/" name ".txt"
            if (system("[ -f \"" fname "\" ]") == 0) {
                while ((getline content < fname) > 0) print content
                close(fname)
                next
            }
        }
        print
    }' "$1" > "$2"
}

# === 渲染单个变体 ===
render() {
    local template="$1" variant="$2"
    local out_dir="$DOCKERFILES_DIR/$VERSION/$variant"
    local boot_pkg
    mkdir -p "$out_dir"

    init_blocks "$variant"

    # 引导 JDK 包名（只装这一个，boot_jdk 路径由容器内 javac 反推）
    if [[ "$variant" == "debian" ]]; then
        boot_pkg="openjdk-${V_MAJOR}-jdk-headless"
    else
        boot_pkg="openjdk${V_MAJOR}-jdk"
    fi

    sed \
        -e "s/{DEBIAN_VERSION}/$V_DEBIAN/g" \
        -e "s/{ALPINE_VERSION}/$V_ALPINE/g" \
        -e "s/{JAVA_VERSION}/$V_JAVA_VERSION/g" \
        -e "s|{SOURCE_URL}|$V_SOURCE_URL|g" \
        -e "s/{BOOT_JDK_PACKAGE}/$boot_pkg/g" \
        -e "s/{JDK_IMAGE_SUBDIR}/$V_JDK_IMAGE_SUBDIR/g" \
        "$SCRIPT_DIR/$template" > "$out_dir/Dockerfile.tmp"

    replace_blocks "$out_dir/Dockerfile.tmp" "$out_dir/Dockerfile" "$BLOCKS_DIR/$variant"
    rm -f "$out_dir/Dockerfile.tmp"

    render_entrypoint "$variant" "$out_dir"
    cp "$SCRIPT_DIR/adoptium-gpg.asc" "$out_dir/"
    echo "  dockerfiles/$VERSION/$variant/Dockerfile" >&2
}

# === entrypoint.sh：上游唯一两处差异是 shebang（debian=bash / alpine=sh）与 JDK8 的 cacerts 路径 ===
render_entrypoint() {
    local variant="$1" out_dir="$2"
    local shebang cacerts

    if [[ "$variant" == "debian" ]]; then
        shebang='#!/usr/bin/env bash'
    else
        shebang='#!/usr/bin/env sh'
    fi

    if ((V_MAJOR == 8)); then
        cacerts='$JAVA_HOME/jre/lib/security/cacerts'
    else
        cacerts='$JAVA_HOME/lib/security/cacerts'
    fi

    # 占位符必须与模板里其余 ${JRE_CACERTS_PATH} 变量引用不同名，否则会被一并替换
    sed \
        -e "s|{SHEBANG}|$shebang|" \
        -e "s|{CACERTS_PATH}|$cacerts|" \
        "$SCRIPT_DIR/entrypoint.sh.template" > "$out_dir/entrypoint.sh"
}

render Dockerfile-debian.template debian
render Dockerfile-alpine.template alpine

echo "Done." >&2

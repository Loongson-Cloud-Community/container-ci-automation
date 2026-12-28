#!/usr/bin/env bash
# library/haproxy/template/update.sh
# 接收完整版本号（如 3.5.1），下载上游对应版本线目录的成品 Dockerfile 与辅助文件，
# 基础镜像替换为本仓库统一版本后输出到 ../dockerfiles/{version}/{variant}/
# （erlang 模式：上游按版本线目录提交成品 Dockerfile，无模板渲染）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 3.5.1)}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid version format: $VERSION (expected X.Y.Z)" >&2
    exit 1
fi

# 基础镜像版本（集中管理）
#   Debian 统一 forky 为 loong64 平台硬约束（上游为 trixie-slim），不随上游 suite 变化
#   alpine 对齐仓库统一版本（上游为 3.25）
debian_version="forky"
alpine_version="3.24"

UPSTREAM_REPO="https://github.com/docker-library/haproxy.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 -q "$UPSTREAM_REPO" "$TMP_DIR/upstream"

# 版本线 = 版本号去掉末段（3.5.1 → 3.5），即上游 {X.Y}/ 目录名
line="${VERSION%.*}"
src="$TMP_DIR/upstream/$line"

if [[ ! -f "$src/Dockerfile" ]]; then
    echo "ERROR: 上游无版本线目录 $line（$src），版本线命名可能变化" >&2
    exit 1
fi
if ! grep -q "^ENV HAPROXY_VERSION $VERSION" "$src/Dockerfile"; then
    echo "ERROR: 上游 $line 线 Dockerfile 的 HAPROXY_VERSION 与请求版本 $VERSION 不符" >&2
    exit 1
fi

DOCKERFILES_DIR="../dockerfiles/$VERSION"

for variant in debian alpine; do
    if [[ "$variant" == "alpine" ]]; then
        subdir="$src/alpine"
        base_new="alpine:${alpine_version}"
    else
        subdir="$src"
        base_new="debian:${debian_version}-slim"
    fi

    out_dir="$DOCKERFILES_DIR/$variant"
    mkdir -p "$out_dir"
    cp "$subdir/Dockerfile" "$subdir/docker-entrypoint.sh" "$out_dir/"

    # 仅替换 FROM 行的基础镜像（上游 FROM debian:trixie-slim / alpine:3.x）
    sed -i -E "s|^FROM .*|FROM $base_new|" "$out_dir/Dockerfile"
    if ! grep -q "^FROM $base_new" "$out_dir/Dockerfile"; then
        echo "ERROR: FROM 替换失败: $out_dir/Dockerfile" >&2
        exit 1
    fi

    # Debian 变体: haproxy 默认启用 USE_LIBCRYPT/USE_CRYPT_H（linux-glibc 目标），
    # 编译需要 <crypt.h>、链接需要 -lcrypt；Debian 上 /usr/include/crypt.h 与
    # libcrypt.so 由 libcrypt-dev 提供（libc6-dev 不含），缺包会导致
    # src/cfgparse.c:19 fatal error: crypt.h: No such file or directory
    # （上游构建依赖列表无此包，此处按需注入，上游若已自带则跳过）
    if [[ "$variant" == "debian" ]]; then
        if ! grep -q $'^\t\tlibc6-dev \\\\$' "$out_dir/Dockerfile"; then
            echo "ERROR: 未找到构建依赖 libc6-dev 行（上游 Dockerfile 结构变化）: $out_dir/Dockerfile" >&2
            exit 1
        fi
        if ! grep -q $'^\t\tlibcrypt-dev \\\\$' "$out_dir/Dockerfile"; then
            sed -i 's|^\t\tlibc6-dev \\$|&\n\t\tlibcrypt-dev \\|' "$out_dir/Dockerfile"
        fi
        if ! grep -q $'^\t\tlibcrypt-dev \\\\$' "$out_dir/Dockerfile"; then
            echo "ERROR: libcrypt-dev 注入失败: $out_dir/Dockerfile" >&2
            exit 1
        fi
    fi

    echo "  $variant → $out_dir/Dockerfile" >&2
done

echo "✓ haproxy $VERSION: 所有变体已生成" >&2

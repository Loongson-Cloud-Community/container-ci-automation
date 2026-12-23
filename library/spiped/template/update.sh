#!/usr/bin/env bash
# library/spiped/template/update.sh
# 接收完整版本号（如 1.6.4），下载上游对应版本线目录的成品 Dockerfile 与辅助文件，
# 基础镜像替换为本仓库统一版本后输出到 ../dockerfiles/{version}/{variant}/
# （erlang 模式：上游提交成品 Dockerfile，无模板渲染，apply-templates.sh 为空操作）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.6.4)}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid version format: $VERSION (expected X.Y.Z)" >&2
    exit 1
fi

# 基础镜像版本（集中管理）
#   Debian 统一 forky 为 loong64 平台硬约束（上游为 trixie-slim），不随上游 suite 变化
#   alpine 对齐仓库统一版本
debian_version="forky"
alpine_version="3.24"

REPO_URL="https://github.com/TimWolla/docker-spiped.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 -q "$REPO_URL" "$TMP_DIR/upstream"

# 版本线 = 版本号去掉末段（1.6.4 → 1.6），即上游 {X.Y}/ 目录名
line="${VERSION%.*}"
src="$TMP_DIR/upstream/$line"

if [[ ! -f "$src/Dockerfile" ]]; then
    echo "ERROR: 上游无版本线目录 $line（$src），版本线命名可能变化" >&2
    exit 1
fi
if ! grep -q "SPIPED_VERSION=$VERSION" "$src/Dockerfile"; then
    echo "ERROR: 上游 $line 线 Dockerfile 的 SPIPED_VERSION 与请求版本 $VERSION 不符" >&2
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
    cp "$subdir/Dockerfile" "$subdir/docker-entrypoint.sh" "$subdir/spiped-generate-key.sh" "$out_dir/"

    # 仅替换 FROM 行的基础镜像（上游 FROM debian:trixie-slim / alpine:3.x）
    sed -i -E "s|^FROM .*|FROM $base_new|" "$out_dir/Dockerfile"
    if ! grep -q "^FROM $base_new" "$out_dir/Dockerfile"; then
        echo "ERROR: FROM 替换失败: $out_dir/Dockerfile" >&2
        exit 1
    fi

    echo "  $variant → $out_dir/Dockerfile" >&2
done

echo "✓ spiped $VERSION: 所有变体已生成" >&2

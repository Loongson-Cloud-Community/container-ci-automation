#!/usr/bin/env bash
# library/nextcloud/template/update.sh
# 接收完整版本号（如 35.0.4），下载上游对应版本线目录各变体的成品 Dockerfile 与辅助文件，
# 基础镜像适配本地 library/php tag 后输出到 ../dockerfiles/{version}/{variant}/
# （erlang 模式：上游按 {大版本}/{apache,fpm,fpm-alpine}/ 提交成品目录，无模板渲染）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 35.0.4)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

UPSTREAM_REPO="https://github.com/nextcloud/docker.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 -q "$UPSTREAM_REPO" "$TMP_DIR/upstream"

# 版本线 = 大版本号（35.0.4 → 35），即上游 {N}/ 目录名（动态目录，新版本线自动适配）
line="${VERSION%%.*}"
src="$TMP_DIR/upstream/$line"

if [[ ! -d "$src" ]]; then
    echo "ERROR: 上游无版本线目录 $line（$src）" >&2
    exit 1
fi

DOCKERFILES_DIR="../dockerfiles/$VERSION"

for variant in apache fpm fpm-alpine; do
    if [[ ! -f "$src/$variant/Dockerfile" ]]; then
        echo "ERROR: 上游无变体目录 $line/$variant" >&2
        exit 1
    fi

    out_dir="$DOCKERFILES_DIR/$variant"
    mkdir -p "$out_dir"
    cp -r "$src/$variant/." "$out_dir/"

    # 版本校验：上游成品目录只保留当前版本，版本不符时显式报错而不是产出错误镜像
    if ! grep -q "^ENV NEXTCLOUD_VERSION $VERSION" "$out_dir/Dockerfile"; then
        echo "ERROR: 上游 $line 线 $variant 变体当前版本不是 $VERSION" >&2
        exit 1
    fi

    # 基础镜像适配本地 library/php tag（集中规则，不逐变体硬编码）：
    #   php:{X}-fpm-alpine{N} / php:{X}-fpm{N}（上游 alpine 口味的两种写法）→ php:{X}-alpine-fpm
    #   php:{X}-{apache|fpm}-{suite} → php:{X}-{apache|fpm}（本地 tag 无 suite 后缀）
    sed -i -E \
        -e 's#^FROM php:([0-9.]+)-fpm-alpine[0-9.]*#FROM php:\1-alpine-fpm#' \
        -e 's#^FROM php:([0-9.]+)-fpm[0-9.]+#FROM php:\1-alpine-fpm#' \
        -e 's#^FROM php:([0-9.]+)-(apache|fpm)-[a-z]+#FROM php:\1-\2#' \
        "$out_dir/Dockerfile"
    if ! grep -qE '^FROM php:[0-9.]+-(apache|fpm|alpine-fpm)$' "$out_dir/Dockerfile"; then
        echo "ERROR: FROM 适配失败: $out_dir/Dockerfile" >&2
        exit 1
    fi

    echo "  $variant → $out_dir/Dockerfile" >&2
done

echo "✓ nextcloud $VERSION: 所有变体已生成（版本线 $line）" >&2

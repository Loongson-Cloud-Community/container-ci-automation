#!/usr/bin/env bash
# library/phpmyadmin/template/update.sh
# 接收完整版本号（如 5.2.3），下载上游 phpmyadmin/docker 提交的成品变体目录
# （apache / fpm / fpm-alpine），输出到 ../dockerfiles/{version}/{variant}/
# （erlang 模式：上游提交成品 Dockerfile，无模板渲染，apply-templates.sh 为空操作）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 5.2.3)}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid version format: $VERSION (expected X.Y.Z)" >&2
    exit 1
fi

UPSTREAM_REPO="https://github.com/phpmyadmin/docker.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 -q "$UPSTREAM_REPO" "$TMP_DIR/upstream"

DOCKERFILES_DIR="../dockerfiles/$VERSION"

for variant in apache fpm fpm-alpine; do
    src="$TMP_DIR/upstream/$variant"
    if [[ ! -f "$src/Dockerfile" ]]; then
        echo "ERROR: 上游无变体目录 $variant（$src）" >&2
        exit 1
    fi

    out_dir="$DOCKERFILES_DIR/$variant"
    mkdir -p "$out_dir"
    cp "$src"/* "$out_dir/"

    # 版本校验：上游成品目录只保留当前版本，版本不符时显式报错而不是产出错误镜像
    if ! grep -q "^ENV VERSION=$VERSION" "$out_dir/Dockerfile"; then
        echo "ERROR: 上游 $variant 变体当前版本不是 $VERSION（上游成品目录仅存最新版）" >&2
        exit 1
    fi

    # fpm-alpine 口味基础镜像适配本地 library/php 命名：
    # 上游 php:{X}-fpm-alpine → 本地 tag {X}-alpine-fpm（见 AGENTS.md 改动清单）
    if [[ "$variant" == "fpm-alpine" ]]; then
        sed -i -E 's|^FROM php:([0-9.]+)-fpm-alpine|FROM php:\1-alpine-fpm|' "$out_dir/Dockerfile"
        if ! grep -qE '^FROM php:[0-9.]+-alpine-fpm' "$out_dir/Dockerfile"; then
            echo "ERROR: fpm-alpine FROM 适配失败: $out_dir/Dockerfile" >&2
            exit 1
        fi
    fi

    echo "  $variant → $out_dir/Dockerfile" >&2
done

echo "✓ phpmyadmin $VERSION: 所有变体已生成" >&2

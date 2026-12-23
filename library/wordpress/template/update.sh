#!/usr/bin/env bash
# library/wordpress/template/update.sh
# 接收完整版本号（如 7.2.0），下载上游 latest 系列对应 PHP 线各变体的成品 Dockerfile
# 与辅助文件，输出到 ../dockerfiles/{version}/{variant}/
# （erlang 模式：上游按 {series}/php{X.Y}/{variant}/ 提交成品 Dockerfile，无模板渲染）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 7.2.0)}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid version format: $VERSION (expected X.Y.Z)" >&2
    exit 1
fi

# 系列与 PHP 版本线（集中管理）：
#   series=latest 为 WordPress 正式线（上游另有 beta / cli 系列，不迁移）
#   php_version 为单基础镜像版本线（约束 6；取 container-ci 旧流水线短标签族的规范线 8.3），
#   上游淘汰该 PHP 线时本脚本显式报错，届时调整此值
series="latest"
php_version="8.3"

UPSTREAM_REPO="https://github.com/docker-library/wordpress.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 -q "$UPSTREAM_REPO" "$TMP_DIR/upstream"

src="$TMP_DIR/upstream/$series/php$php_version"
if [[ ! -d "$src" ]]; then
    echo "ERROR: 上游无目录 $series/php$php_version（PHP 版本线可能已淘汰，请调整 php_version）" >&2
    exit 1
fi

# 版本校验：上游 Dockerfile 内 pin 的 tarball 版本为 X.Y（如 version='7.2'），
# 与请求版本 7.2.0 的前两段一致；不一致时显式报错而不是产出错误镜像
if ! grep -q "version='${VERSION%.*}'" "$src/apache/Dockerfile"; then
    echo "ERROR: 上游 $series/php$php_version 当前版本与请求版本 $VERSION 不符" >&2
    exit 1
fi

DOCKERFILES_DIR="../dockerfiles/$VERSION"

for variant in apache fpm fpm-alpine; do
    if [[ ! -f "$src/$variant/Dockerfile" ]]; then
        echo "ERROR: 上游无变体目录 $series/php$php_version/$variant" >&2
        exit 1
    fi

    out_dir="$DOCKERFILES_DIR/$variant"
    mkdir -p "$out_dir"
    cp "$src/$variant"/* "$out_dir/"

    # fpm-alpine 口味基础镜像适配本地 library/php 命名：
    # 上游 php:{X}-fpm-alpine → 本地 tag {X}-alpine-fpm（同 library/phpmyadmin、library/yourls）
    if [[ "$variant" == "fpm-alpine" ]]; then
        sed -i -E 's|^FROM php:([0-9.]+)-fpm-alpine|FROM php:\1-alpine-fpm|' "$out_dir/Dockerfile"
        if ! grep -qE '^FROM php:[0-9.]+-alpine-fpm' "$out_dir/Dockerfile"; then
            echo "ERROR: fpm-alpine FROM 适配失败: $out_dir/Dockerfile" >&2
            exit 1
        fi
    fi

    echo "  $variant → $out_dir/Dockerfile" >&2
done

echo "✓ wordpress $VERSION: 所有变体已生成（series=$series, php=$php_version）" >&2

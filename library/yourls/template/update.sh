#!/usr/bin/env bash
# library/yourls/template/update.sh
# 接收完整版本号（如 1.10.6），下载 YOURLS 源码 tarball 计算 sha256，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.10.6)}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid version format: $VERSION (expected X.Y.Z)" >&2
    exit 1
fi

# 基础镜像 PHP 版本线（集中管理；跟随上游 Dockerfile.template 的 pin）
# 本地 library/php 需提供 php:{PHP_VERSION}-apache / -fpm / -alpine-fpm tag
PHP_VERSION="8.5"

TARBALL_URL="https://github.com/YOURLS/YOURLS/archive/${VERSION}.tar.gz"

TMP_TARBALL="$(mktemp)"
trap 'rm -f "$TMP_TARBALL"' EXIT

echo "下载源码包计算 sha256: $TARBALL_URL" >&2
if ! curl -fsSL --retry 3 --retry-delay 2 -o "$TMP_TARBALL" "$TARBALL_URL"; then
    echo "ERROR: 源码包下载失败（版本 $VERSION 可能尚未发布资产）: $TARBALL_URL" >&2
    exit 1
fi
sha256="$(sha256sum "$TMP_TARBALL" | cut -d' ' -f1)"

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"

new_data=$(
    jq -n \
        --arg version "$VERSION" \
        --arg sha256 "$sha256" \
        --arg php_version "$PHP_VERSION" \
        '{version: $version, sha256: $sha256, php_version: $php_version}'
)
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ yourls $VERSION: sha256=$sha256, php=$PHP_VERSION" >&2

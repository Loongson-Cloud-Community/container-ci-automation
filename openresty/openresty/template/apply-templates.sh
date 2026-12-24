#!/usr/bin/env bash
# openresty/openresty/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 alpine / fat 两个变体模板。
# fat 变体 FROM 本项目 alpine 变体镜像，构建顺序 = config.yml 变体顺序（同 library/nginx 约束）
set -Eeuo pipefail
VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }
get() { jq -r --arg v "$VERSION" ".[\$v].$1 // empty" "$SCRIPT_DIR/versions.json"; }
V_VERSION=$(get version); [[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found" >&2; exit 1; }
for variant in alpine fat; do
    out_dir="$PROJECT_DIR/dockerfiles/$VERSION/$variant"
    mkdir -p "$out_dir"
    sed \
        -e "s/{VERSION}/$V_VERSION/g" \
        -e "s|{ALPINE_VERSION}|$(get alpine_version)|g" \
        -e "s/{OPENSSL_VERSION}/$(get openssl_version)/g" \
        -e "s/{OPENSSL_PATCH_VERSION}/$(get openssl_patch_version)/g" \
        -e "s/{PCRE_VERSION}/$(get pcre_version)/g" \
        -e "s/{PCRE_SHA256}/$(get pcre_sha256)/g" \
        "$SCRIPT_DIR/Dockerfile-$variant.template" > "$out_dir/Dockerfile"
    if grep -qE '\{(VERSION|ALPINE_VERSION|OPENSSL_VERSION|OPENSSL_PATCH_VERSION|PCRE_VERSION|PCRE_SHA256)\}' "$out_dir/Dockerfile"; then
        echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
    fi
    echo "  $variant → $out_dir/Dockerfile" >&2
done
echo "✓ openresty $V_VERSION: 所有变体已生成" >&2

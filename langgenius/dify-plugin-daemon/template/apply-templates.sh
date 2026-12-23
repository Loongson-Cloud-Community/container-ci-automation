#!/usr/bin/env bash
# langgenius/dify-plugin-daemon/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 local / serverless 两个变体模板
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }

get() { jq -r --arg v "$VERSION" ".[\$v].$1 // empty" "$SCRIPT_DIR/versions.json"; }
V_VERSION=$(get version)
[[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found in versions.json" >&2; exit 1; }

for variant in local serverless; do
    out_dir="$DOCKERFILES_DIR/$VERSION/$variant"
    mkdir -p "$out_dir"
    sed \
        -e "s/{VERSION}/$V_VERSION/g" \
        -e "s/{GOLANG_VERSION}/$(get golang_version)/g" \
        -e "s|{DEBIAN_VERSION}|$(get debian_version)|g" \
        -e "s|{ALPINE_VERSION}|$(get alpine_version)|g" \
        -e "s/{UV_VERSION}/$(get uv_version)/g" \
        "$SCRIPT_DIR/Dockerfile-$variant.template" > "$out_dir/Dockerfile"
    if grep -qE '\{(VERSION|GOLANG_VERSION|DEBIAN_VERSION|ALPINE_VERSION|UV_VERSION)\}' "$out_dir/Dockerfile"; then
        echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
    fi
    echo "  $variant → $out_dir/Dockerfile" >&2
done

echo "✓ dify-plugin-daemon $V_VERSION: 所有变体已生成" >&2

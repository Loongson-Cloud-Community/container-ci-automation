#!/usr/bin/env bash
# library/bash/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 alpine 变体模板
set -Eeuo pipefail
VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }
get() { jq -r --arg v "$VERSION" ".[\$v].$1 // empty" "$SCRIPT_DIR/versions.json"; }
V_VERSION=$(get version); [[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found" >&2; exit 1; }
out_dir="$PROJECT_DIR/dockerfiles/$VERSION/alpine"
mkdir -p "$out_dir"
sed \
    -e "s/{VERSION}/$V_VERSION/g" \
    -e "s/{BASELINE}/$(get baseline)/g" \
    -e "s/{BASELINE_PATCH}/$(get baseline_patch)/g" \
    -e "s/{LATEST_PATCH}/$(get latest_patch)/g" \
    -e "s|{ALPINE_VERSION}|$(get alpine_version)|g" \
    "$SCRIPT_DIR/Dockerfile-alpine.template" > "$out_dir/Dockerfile"
if grep -qE '\{(VERSION|BASELINE|BASELINE_PATCH|LATEST_PATCH|ALPINE_VERSION)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi
echo "  alpine → $out_dir/Dockerfile" >&2
echo "✓ bash $V_VERSION: 所有变体已生成" >&2

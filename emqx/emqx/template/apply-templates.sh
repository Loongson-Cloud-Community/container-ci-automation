#!/usr/bin/env bash
# emqx/emqx/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 debian 变体模板并复制辅助文件
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }

V=$(jq -r --arg v "$VERSION" '.[$v] // empty | @base64' "$SCRIPT_DIR/versions.json")
[[ -n "$V" ]] || { echo "ERROR: Version $VERSION not found in versions.json" >&2; exit 1; }
get() { echo "$V" | base64 -d | jq -r ".$1"; }

out_dir="$DOCKERFILES_DIR/$VERSION/debian"
mkdir -p "$out_dir"
sed \
    -e "s/{VERSION}/$(get version)/g" \
    -e "s/{PKG_TAG}/$(get raw_version)/g" \
    -e "s/{PKG_NAME}/$(get emqx_name)/g" \
    -e "s/{PKG_ID}/$(get id)/g" \
    -e "s/{PKG_VERSION_ID}/$(get version_id)/g" \
    -e "s/{SHA256_LOONG64}/$(get sha256_loong64)/g" \
    -e "s|{DEBIAN_VERSION}|$(get debian_version)|g" \
    "$SCRIPT_DIR/Dockerfile-debian.template" > "$out_dir/Dockerfile"
if grep -qE '\{(VERSION|PKG_TAG|PKG_NAME|PKG_ID|PKG_VERSION_ID|SHA256_LOONG64|DEBIAN_VERSION)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi
cp "$SCRIPT_DIR/docker-entrypoint.sh" "$out_dir/"
echo "  debian → $out_dir/Dockerfile" >&2
echo "✓ emqx $VERSION: 所有变体已生成" >&2

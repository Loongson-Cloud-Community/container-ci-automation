#!/usr/bin/env bash
# docker/dockerfile/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 default 变体模板（modify.py 补丁集已固化在模板内）
set -Eeuo pipefail
VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }
get() { jq -r --arg v "$VERSION" ".[\$v].$1 // empty" "$SCRIPT_DIR/versions.json"; }
V_VERSION=$(get version); [[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found" >&2; exit 1; }
out_dir="$PROJECT_DIR/dockerfiles/$VERSION/default"
mkdir -p "$out_dir"
sed -e "s/{GO_VERSION}/$(get go_version)/g" \
    "$SCRIPT_DIR/Dockerfile-default.template" > "$out_dir/Dockerfile"
if grep -qE '\{GO_VERSION\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi
echo "  default → $out_dir/Dockerfile" >&2
echo "✓ dockerfile $V_VERSION: 所有变体已生成" >&2

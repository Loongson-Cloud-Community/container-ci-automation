#!/usr/bin/env bash
# google/cadvisor/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 alpine 变体模板并复制辅助脚本
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }

V_VERSION=$(jq -r --arg v "$VERSION" '.[$v].version // empty' "$SCRIPT_DIR/versions.json")
V_ALPINE=$(jq -r --arg v "$VERSION" '.[$v].alpine_version // empty' "$SCRIPT_DIR/versions.json")
[[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found in versions.json" >&2; exit 1; }

KNOWN_PLACEHOLDERS='{CADVISOR_VERSION}|{ALPINE_VERSION}'

out_dir="$DOCKERFILES_DIR/$VERSION/alpine"
mkdir -p "$out_dir"
sed \
    -e "s/{CADVISOR_VERSION}/$V_VERSION/g" \
    -e "s|{ALPINE_VERSION}|$V_ALPINE|g" \
    "$SCRIPT_DIR/Dockerfile-alpine.template" > "$out_dir/Dockerfile"
if grep -qE "$KNOWN_PLACEHOLDERS" "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符:" >&2
    grep -nE "$KNOWN_PLACEHOLDERS" "$out_dir/Dockerfile" >&2
    exit 1
fi
cp "$SCRIPT_DIR/entrypoint.sh" "$SCRIPT_DIR/healthcheck.sh" "$out_dir/"
echo "  alpine → $out_dir/Dockerfile" >&2
echo "✓ cadvisor $V_VERSION: 所有变体已生成" >&2

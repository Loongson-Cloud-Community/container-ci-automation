#!/usr/bin/env bash
# minio/minio/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 debian 变体模板（多阶段源码构建）
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }

V_VERSION=$(jq -r --arg v "$VERSION" '.[$v].version // empty' "$SCRIPT_DIR/versions.json")
V_MC=$(jq -r --arg v "$VERSION" '.[$v].mc_version // empty' "$SCRIPT_DIR/versions.json")
V_DEBIAN=$(jq -r --arg v "$VERSION" '.[$v].debian_version // empty' "$SCRIPT_DIR/versions.json")
[[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found in versions.json" >&2; exit 1; }

out_dir="$DOCKERFILES_DIR/$VERSION/debian"
mkdir -p "$out_dir"
sed \
    -e "s/{VERSION}/$V_VERSION/g" \
    -e "s/{MC_VERSION}/$V_MC/g" \
    -e "s|{DEBIAN_VERSION}|$V_DEBIAN|g" \
    "$SCRIPT_DIR/Dockerfile-debian.template" > "$out_dir/Dockerfile"
if grep -qE '\{(VERSION|MC_VERSION|DEBIAN_VERSION)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi
echo "  debian → $out_dir/Dockerfile" >&2
echo "✓ minio $V_VERSION: 所有变体已生成" >&2

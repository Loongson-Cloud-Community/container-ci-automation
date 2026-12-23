#!/usr/bin/env bash
# fluent/fluentd/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 debian 变体模板（{BLOCK_GEMS} 整段注入）
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }

V_VERSION=$(jq -r --arg v "$VERSION" '.[$v].version // empty' "$SCRIPT_DIR/versions.json")
V_RUBY=$(jq -r --arg v "$VERSION" '.[$v].ruby_version // empty' "$SCRIPT_DIR/versions.json")
V_GEMS=$(jq -r --arg v "$VERSION" '.[$v].block_gems // empty' "$SCRIPT_DIR/versions.json")
[[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found in versions.json" >&2; exit 1; }

out_dir="$DOCKERFILES_DIR/$VERSION/debian"
mkdir -p "$out_dir"
# {BLOCK_GEMS} 是多行文本，用 awk 注入（sed 无法处理换行）
awk -v ver="$V_VERSION" -v ruby="$V_RUBY" -v gems="$V_GEMS" '
    {
        gsub(/\{VERSION\}/, ver)
        gsub(/\{RUBY_VERSION\}/, ruby)
        if ($0 ~ /\{BLOCK_GEMS\}/) { print gems; next }
        print
    }' "$SCRIPT_DIR/Dockerfile-debian.template" > "$out_dir/Dockerfile"
if grep -qE '\{(VERSION|RUBY_VERSION|BLOCK_GEMS)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi
echo "  debian → $out_dir/Dockerfile" >&2
echo "✓ fluentd $V_VERSION: 所有变体已生成" >&2

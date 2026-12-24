#!/usr/bin/env bash
# apache/flink/template/apply-templates.sh
# 接收版本号，读取 versions.json，渲染 debian 变体模板（多行条件块用 awk 注入）
set -Eeuo pipefail
VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }
get() { jq -r --arg v "$VERSION" ".[\$v].$1 // empty" "$SCRIPT_DIR/versions.json"; }
V_VERSION=$(get version); [[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found" >&2; exit 1; }
out_dir="$PROJECT_DIR/dockerfiles/$VERSION/debian"
mkdir -p "$out_dir"
awk -v ver="$V_VERSION" -v atb="$(get after_tgz_block)" -v beb="$(get before_entrypoint_block)" '
    {
        gsub(/\{FLINK_VER\}/, ver)
        if ($0 ~ /\{AFTER_TGZ_BLOCK\}/) { if (atb != "") print atb; next }
        if ($0 ~ /\{BEFORE_ENTRYPOINT_BLOCK\}/) { if (beb != "") print beb; next }
        print
    }' "$SCRIPT_DIR/Dockerfile-debian.template" > "$out_dir/Dockerfile"
if grep -qE '\{(FLINK_VER|AFTER_TGZ_BLOCK|BEFORE_ENTRYPOINT_BLOCK)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi
echo "  debian → $out_dir/Dockerfile" >&2
echo "✓ flink $V_VERSION: 所有变体已生成" >&2

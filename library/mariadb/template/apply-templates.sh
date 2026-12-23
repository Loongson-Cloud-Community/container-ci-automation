#!/usr/bin/env bash
# library/mariadb/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染模板（entrypoint 同步注入版本）并复制辅助文件
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }

V_VERSION=$(jq -r --arg v "$VERSION" '.[$v].version // empty' "$SCRIPT_DIR/versions.json")
[[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found in versions.json" >&2; exit 1; }

out_dir="$DOCKERFILES_DIR/$VERSION/debian"
mkdir -p "$out_dir"
sed -e "s/{VERSION}/$V_VERSION/g" "$SCRIPT_DIR/Dockerfile-debian.template" > "$out_dir/Dockerfile"
# 上游 docker-entrypoint.sh 内也带版本字符串（__MARIADB_VER__），同源注入
sed -e "s/{VERSION}/$V_VERSION/g" "$SCRIPT_DIR/docker-entrypoint.sh" > "$out_dir/docker-entrypoint.sh"
cp "$SCRIPT_DIR/healthcheck.sh" "$out_dir/"
if grep -qE '\{VERSION\}' "$out_dir/Dockerfile" "$out_dir/docker-entrypoint.sh"; then
    echo "ERROR: 有未替换的占位符" >&2; exit 1
fi
echo "  debian → $out_dir/Dockerfile" >&2
echo "✓ mariadb $V_VERSION: 所有变体已生成" >&2

#!/usr/bin/env bash
# library/neo4j/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 community 变体模板
set -Eeuo pipefail
VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }
get() { jq -r --arg v "$VERSION" ".[\$v].$1 // empty" "$SCRIPT_DIR/versions.json"; }
V_VERSION=$(get version); [[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found" >&2; exit 1; }
out_dir="$PROJECT_DIR/dockerfiles/$VERSION/community"
mkdir -p "$out_dir"
sed \
    -e "s/{JDK_VER}/$(get jdk_ver)/g" \
    -e "s|{DEBIAN_VERSION}|$(get debian_version)|g" \
    -e "s/{NEO4J_TARBALL}/$(get neo4j_tarball)/g" \
    -e "s/{NEO4J_EDITION}/$(get neo4j_edition)/g" \
    -e "s|{NEO4J_URI}|$(get neo4j_uri)|g" \
    "$SCRIPT_DIR/Dockerfile-community.template" > "$out_dir/Dockerfile"
if grep -qE '\{(JDK_VER|DEBIAN_VERSION|NEO4J_TARBALL|NEO4J_EDITION|NEO4J_URI)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi
echo "  community → $out_dir/Dockerfile" >&2
echo "✓ neo4j $V_VERSION: 所有变体已生成" >&2

#!/usr/bin/env bash
# library/gcc/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 Debian 变体模板
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>  (e.g. $0 13.5.0)}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

if [[ ! -f "$SCRIPT_DIR/versions.json" ]]; then
    echo "ERROR: versions.json not found. Run update.sh first." >&2
    exit 1
fi

V_VERSION=$(jq -r --arg v "$VERSION" '.[$v].version // empty' "$SCRIPT_DIR/versions.json")
V_COMPRESSION=$(jq -r --arg v "$VERSION" '.[$v].compression // empty' "$SCRIPT_DIR/versions.json")
V_DEBIAN=$(jq -r --arg v "$VERSION" '.[$v].debian_version // empty' "$SCRIPT_DIR/versions.json")

if [[ -z "$V_VERSION" ]]; then
    echo "ERROR: Version $VERSION not found in versions.json" >&2
    exit 1
fi

# 渲染后校验：不允许残留任何本项目已知占位符
KNOWN_PLACEHOLDERS='{GCC_VERSION}|{GCC_COMPRESSION}|{DEBIAN_VERSION}'

render() {
    local template="$1" variant="$2"
    local out_dir="$DOCKERFILES_DIR/$VERSION/$variant"
    mkdir -p "$out_dir"
    sed \
        -e "s/{GCC_VERSION}/$V_VERSION/g" \
        -e "s/{GCC_COMPRESSION}/$V_COMPRESSION/g" \
        -e "s/{DEBIAN_VERSION}/$V_DEBIAN/g" \
        "$SCRIPT_DIR/$template" > "$out_dir/Dockerfile"
    if grep -qE "$KNOWN_PLACEHOLDERS" "$out_dir/Dockerfile"; then
        echo "ERROR: $out_dir/Dockerfile 有未替换的占位符:" >&2
        grep -nE "$KNOWN_PLACEHOLDERS" "$out_dir/Dockerfile" >&2
        exit 1
    fi
    echo "  $variant → $out_dir/Dockerfile" >&2
}

render Dockerfile-debian.template debian

echo "✓ gcc $V_VERSION: 所有变体已生成" >&2

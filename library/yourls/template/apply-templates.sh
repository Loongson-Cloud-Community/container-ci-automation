#!/usr/bin/env bash
# library/yourls/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 3 个变体模板并复制辅助文件
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.10.6)}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

if [[ ! -f "$SCRIPT_DIR/versions.json" ]]; then
    echo "ERROR: versions.json not found. Run update.sh first." >&2
    exit 1
fi

V_VERSION=$(jq -r --arg v "$VERSION" '.[$v].version // empty' "$SCRIPT_DIR/versions.json")
V_SHA256=$(jq -r --arg v "$VERSION" '.[$v].sha256 // empty' "$SCRIPT_DIR/versions.json")
V_PHP=$(jq -r --arg v "$VERSION" '.[$v].php_version // empty' "$SCRIPT_DIR/versions.json")

if [[ -z "$V_VERSION" ]]; then
    echo "ERROR: Version $VERSION not found in versions.json" >&2
    exit 1
fi

# 渲染后校验：不允许残留任何本项目已知占位符
KNOWN_PLACEHOLDERS='{VERSION}|{SHA256}|{PHP_VERSION}'

render() {
    # render <template> <variant-dir>
    local template="$1" variant="$2"
    local out_dir="$DOCKERFILES_DIR/$VERSION/$variant"
    mkdir -p "$out_dir"
    sed \
        -e "s/{VERSION}/$V_VERSION/g" \
        -e "s/{SHA256}/$V_SHA256/g" \
        -e "s/{PHP_VERSION}/$V_PHP/g" \
        "$SCRIPT_DIR/$template" > "$out_dir/Dockerfile"
    if grep -qE "$KNOWN_PLACEHOLDERS" "$out_dir/Dockerfile"; then
        echo "ERROR: $out_dir/Dockerfile 有未替换的占位符:" >&2
        grep -nE "$KNOWN_PLACEHOLDERS" "$out_dir/Dockerfile" >&2
        exit 1
    fi
    cp "$SCRIPT_DIR/container-entrypoint.sh" "$SCRIPT_DIR/config-container.php" "$out_dir/"
    echo "  $variant → $out_dir/Dockerfile" >&2
}

render Dockerfile-apache.template apache
cp -r "$SCRIPT_DIR/files" "$DOCKERFILES_DIR/$VERSION/apache/"

render Dockerfile-fpm.template fpm
render Dockerfile-fpm-alpine.template fpm-alpine

echo "✓ yourls $V_VERSION: 所有变体已生成" >&2

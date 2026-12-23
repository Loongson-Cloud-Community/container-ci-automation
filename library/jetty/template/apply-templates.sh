#!/usr/bin/env bash
# library/jetty/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染各 JDK 变体模板并复制辅助文件。
# 变体名形如 jdk{N}[-alpine]，基础镜像由变体名推导（eclipse-temurin:{N}[-alpine]）
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>  (e.g. $0 12.1.12)}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

if [[ ! -f "$SCRIPT_DIR/versions.json" ]]; then
    echo "ERROR: versions.json not found. Run update.sh first." >&2
    exit 1
fi

V_VERSION=$(jq -r --arg v "$VERSION" '.[$v].version // empty' "$SCRIPT_DIR/versions.json")
if [[ -z "$V_VERSION" ]]; then
    echo "ERROR: Version $VERSION not found in versions.json" >&2
    exit 1
fi

# 变体 → 模板（-alpine 口味用 alpine 模板，其余用 debian 模板）；
# 与 config.yml variants 逐字对应，目录名一致
VARIANTS="jdk17 jdk17-alpine jdk21 jdk21-alpine jdk25 jdk25-alpine"

# 渲染后校验：不允许残留任何本项目已知占位符
KNOWN_PLACEHOLDERS='{JETTY_VERSION}|{BASE_IMAGE}'

for variant in $VARIANTS; do
    template="Dockerfile-debian.template"
    [[ "$variant" == *-alpine ]] && template="Dockerfile-alpine.template"

    # jdk{N}[-alpine] → eclipse-temurin:{N}[-alpine]（本地 library/eclipse-temurin tag）
    base_image="eclipse-temurin:${variant#jdk}"

    out_dir="$DOCKERFILES_DIR/$VERSION/$variant"
    mkdir -p "$out_dir"
    sed \
        -e "s/{JETTY_VERSION}/$V_VERSION/g" \
        -e "s|{BASE_IMAGE}|$base_image|g" \
        "$SCRIPT_DIR/$template" > "$out_dir/Dockerfile"
    if grep -qE "$KNOWN_PLACEHOLDERS" "$out_dir/Dockerfile"; then
        echo "ERROR: $out_dir/Dockerfile 有未替换的占位符:" >&2
        grep -nE "$KNOWN_PLACEHOLDERS" "$out_dir/Dockerfile" >&2
        exit 1
    fi
    cp "$SCRIPT_DIR/docker-entrypoint.sh" "$SCRIPT_DIR/generate-jetty-start.sh" "$out_dir/"
    echo "  $variant → $out_dir/Dockerfile ($base_image)" >&2
done

echo "✓ jetty $V_VERSION: 所有变体已生成" >&2

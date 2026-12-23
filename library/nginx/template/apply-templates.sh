#!/usr/bin/env bash
# library/nginx/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 7 个变体模板。
# 注意：4 个派生变体 FROM 本项目基础镜像（library/nginx:{NGX_VER}[-alpine[-slim]]），
# 构建顺序依赖基础变体先行（config.yml 变体顺序保证，见 AGENTS.md）
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }

get() { jq -r --arg v "$VERSION" ".[\$v].$1 // empty" "$SCRIPT_DIR/versions.json"; }
V_VERSION=$(get version)
[[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found in versions.json" >&2; exit 1; }

for variant in alpine-slim alpine alpine-perl alpine-otel debian debian-perl debian-otel; do
    # deb 系 / alpine 系的包修订号后缀不同（同上游 get_packagever）
    if [[ "$variant" == debian* ]]; then
        rel="$(get pkg_release)"
    else
        rel="$(get pkg_release_alpine)"
    fi
    out_dir="$DOCKERFILES_DIR/$VERSION/$variant"
    mkdir -p "$out_dir"
    sed \
        -e "s/{NGX_VER}/$V_VERSION/g" \
        -e "s/{NJS_VER}/$(get njs_version)/g" \
        -e "s/{OTEL_VER}/$(get otel_version)/g" \
        -e "s/{PKG_REL}/$rel/g" \
        -e "s/{DYNPKG_REL}/$rel/g" \
        -e "s/{NJS_REL}/$rel/g" \
        -e "s|{DEBIAN_VERSION}|$(get debian_version)|g" \
        -e "s|{ALPINE_VERSION}|$(get alpine_version)|g" \
        "$SCRIPT_DIR/Dockerfile-$variant.template" > "$out_dir/Dockerfile"
    if grep -qE '\{(NGX_VER|NJS_VER|NJS_REL|OTEL_VER|PKG_REL|DYNPKG_REL|DEBIAN_VERSION|ALPINE_VERSION)\}' "$out_dir/Dockerfile"; then
        echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
    fi
    echo "  $variant → $out_dir/Dockerfile" >&2
done

echo "✓ nginx $V_VERSION: 所有变体已生成" >&2

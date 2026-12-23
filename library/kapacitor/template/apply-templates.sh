#!/usr/bin/env bash
# library/kapacitor/template/apply-templates.sh
# 接收版本号，读取 versions.json，使用 sed 渲染 alpine 变体模板。
# 保留 container-ci 旧流水线的版本条件补丁（忠实迁移，见 AGENTS.md 改动清单）：
#   >=1.7：补 kapacitor 用户/目录创建；>=1.8：su-exec → setpriv
set -Eeuo pipefail

VERSION="${1:?Usage: $0 <version>}"
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

[[ -f "$SCRIPT_DIR/versions.json" ]] || { echo "ERROR: versions.json not found. Run update.sh first." >&2; exit 1; }

V_VERSION=$(jq -r --arg v "$VERSION" '.[$v].version // empty' "$SCRIPT_DIR/versions.json")
V_ALPINE=$(jq -r --arg v "$VERSION" '.[$v].alpine_version // empty' "$SCRIPT_DIR/versions.json")
[[ -n "$V_VERSION" ]] || { echo "ERROR: Version $VERSION not found in versions.json" >&2; exit 1; }

out_dir="$DOCKERFILES_DIR/$VERSION/alpine"
mkdir -p "$out_dir"

ver_num=$(( 10#${VERSION%%.*} * 1000 + 10#$(echo "$VERSION" | cut -d. -f2) ))

sed -e "s/{VERSION}/$V_VERSION/g" -e "s|{ALPINE_VERSION}|$V_ALPINE|g" \
    "$SCRIPT_DIR/Dockerfile-alpine.template" > "$out_dir/Dockerfile"

if [[ "$ver_num" -ge 1007 ]]; then
    sed -i 's#apk del .build-deps#& \&\& \\#' "$out_dir/Dockerfile"
    sed -i '/apk del .build-deps/a \
    addgroup -S kapacitor \&\& \\\
    adduser -S kapacitor -G kapacitor \&\& \\\
    mkdir -m 0750 -p /var/lib/kapacitor \&\& \\\
    chown kapacitor:kapacitor /var/lib/kapacitor' "$out_dir/Dockerfile"
fi
[[ "$ver_num" -ge 1008 ]] && sed -i 's/su-exec/setpriv/' "$out_dir/Dockerfile"

if grep -qE '\{(VERSION|ALPINE_VERSION)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi
echo "  alpine → $out_dir/Dockerfile" >&2
echo "✓ kapacitor $V_VERSION: 所有变体已生成" >&2

#!/usr/bin/env bash
# library/gcc/template/update.sh
# 接收完整版本号（如 13.5.0），取上游 docker-library/gcc versions.json 中该版本线的
# 元数据（版本号 / 压缩格式），生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 13.5.0)}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid version format: $VERSION (expected X.Y.Z)" >&2
    exit 1
fi

# 基础镜像版本（集中管理；Debian 统一 forky 为 loong64 平台硬约束，上游为 bookworm/trixie）
debian_version="forky"

# 版本线 = 主版本号（13.5.0 → 13），即上游 {N}/ 目录名与 versions.json 的 key
line="${VERSION%%.*}"

upstream_json="$(wget -qO- https://raw.githubusercontent.com/docker-library/gcc/master/versions.json)"
if ! echo "$upstream_json" | jq -e --arg l "$line" '.[$l]' >/dev/null; then
    echo "ERROR: 上游 versions.json 无版本线 $line（版本线命名可能变化）" >&2
    exit 1
fi

full_version="$(echo "$upstream_json" | jq -r --arg l "$line" '.[$l].version')"
compression="$(echo "$upstream_json" | jq -r --arg l "$line" '.[$l].compression')"

if [[ "$full_version" != "$VERSION" ]]; then
    echo "ERROR: 上游 $line 线当前版本 $full_version 与请求版本 $VERSION 不符" >&2
    exit 1
fi

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"

new_data=$(
    jq -n \
        --arg version "$VERSION" \
        --arg compression "$compression" \
        --arg debian_version "$debian_version" \
        '{version: $version, compression: $compression, debian_version: $debian_version}'
)
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ gcc $VERSION: compression=$compression, debian=$debian_version" >&2

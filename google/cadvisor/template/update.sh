#!/usr/bin/env bash
# google/cadvisor/template/update.sh
# 接收完整版本号（如 0.61.1），校验 loong64 发行资产可下载，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 0.61.1)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理；对齐仓库统一版本）
alpine_version="3.24"

asset_url="https://github.com/loongarch64-releases/cadvisor/releases/download/v${VERSION}/cadvisor"
wget --quiet --spider "$asset_url" || {
    echo "ERROR: loong64 发行资产不存在: $asset_url" >&2
    exit 1
}

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg alpine_version "$alpine_version" \
    '{version: $version, alpine_version: $alpine_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ cadvisor $VERSION: loong64 资产可用" >&2

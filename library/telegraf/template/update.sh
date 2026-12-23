#!/usr/bin/env bash
# library/telegraf/template/update.sh
# 接收完整版本号（如 1.38.0），校验 influxdata 发行包可下载，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.38.0)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理；对齐仓库统一版本）
alpine_version="3.24"
debian_version="forky"

asset_url="https://dl.influxdata.com/telegraf/releases/telegraf-${VERSION}_linux_loong64.tar.gz"
wget --quiet --spider "$asset_url" || { echo "ERROR: 发行包不存在: $asset_url" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg alpine_version "$alpine_version" --arg debian_version "$debian_version" \
    '{version: $version, alpine_version: $alpine_version, debian_version: $debian_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ telegraf $VERSION: 发行包可用" >&2

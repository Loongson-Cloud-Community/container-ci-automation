#!/usr/bin/env bash
# library/mariadb/template/update.sh
# 接收完整版本号（如 11.4.5），校验 loong64 deb 包可下载，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 11.4.5)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 「可构建」判据：loong64 deb 打包资产真实存在
asset_url="https://github.com/loongarch64-releases/mariadb/releases/download/mariadb-${VERSION}/mariadb_deb.tar.gz"
wget --quiet --spider "$asset_url" || { echo "ERROR: loong64 deb 资产不存在: $asset_url" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" '{version: $version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ mariadb $VERSION: loong64 deb 资产可用" >&2

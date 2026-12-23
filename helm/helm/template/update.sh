#!/usr/bin/env bash
# helm/helm/template/update.sh
# 接收完整版本号（如 4.3.3），校验 loong64 发行包可下载，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 4.3.3)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

alpine_version="3.24"   # 对齐仓库统一版本

# 「可构建」判据：get.helm.sh 的 loong64 发行包真实存在
asset_url="https://get.helm.sh/helm-v${VERSION}-linux-loong64.tar.gz"
wget --quiet --spider "$asset_url" || { echo "ERROR: loong64 发行包不存在: $asset_url" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg alpine_version "$alpine_version" \
    '{version: $version, alpine_version: $alpine_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ helm $VERSION: loong64 发行包可用" >&2

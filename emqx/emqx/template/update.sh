#!/usr/bin/env bash
# emqx/emqx/template/update.sh
# 接收完整版本号（如 5.9.1），计算发行包校验和，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"
source ./emqx_lib.sh

VERSION="${1:?Usage: $0 <version>  (e.g. $0 5.9.1)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理；Debian 统一 forky 为 loong64 硬约束，上游为 debian:14-slim）
debian_version="forky"
# 发行包目标平台（上游产物命名）
id="debian"
version_id="13"

emqx_name="$(emqx_pkg_name "$VERSION" | sed 's/-[0-9].*//')"
asset_url="$(emqx_asset_url "$VERSION")"

sha256_loong64="$(wget -qO- "${asset_url}.sha256" | awk '{print $1}')" || {
    echo "ERROR: 发行包 sha256 不存在（loong64 资产缺失或命名变化）: ${asset_url}.sha256" >&2; exit 1
}
[[ -n "$sha256_loong64" ]] || { echo "ERROR: sha256 内容为空: ${asset_url}.sha256" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg raw_version "v$VERSION" \
    --arg emqx_name "$emqx_name" --arg id "$id" --arg version_id "$version_id" \
    --arg sha256_loong64 "$sha256_loong64" --arg debian_version "$debian_version" \
    '{version: $version, raw_version: $raw_version, emqx_name: $emqx_name, id: $id,
      version_id: $version_id, sha256_loong64: $sha256_loong64, debian_version: $debian_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ emqx $VERSION: $emqx_name, sha256=$sha256_loong64" >&2

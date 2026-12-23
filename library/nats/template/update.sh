#!/usr/bin/env bash
# library/nats/template/update.sh
# 接收完整版本号（如 2.15.4），取 nats-server 发行包 loong64 的 sha256，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 2.15.4)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理；对齐仓库统一版本）
alpine_version="3.24"

tarball="nats-server-v${VERSION}-linux-loong64.tar.gz"
asset_url="https://github.com/nats-io/nats-server/releases/download/v${VERSION}/${tarball}"
sums_url="https://github.com/nats-io/nats-server/releases/download/v${VERSION}/SHA256SUMS"

# 「可构建」判据：SHA256SUMS 与资产都存在（tag 可能先于资产上传）
sums="$(wget -qO- "$sums_url")" || { echo "ERROR: SHA256SUMS 不存在: $sums_url" >&2; exit 1; }
wget --quiet --spider "$asset_url" || { echo "ERROR: loong64 发行资产不存在: $asset_url" >&2; exit 1; }

sha256_loong64="$(awk -v f="$tarball" '$2 == f { print $1 }' <<< "$sums")"
[[ -n "$sha256_loong64" ]] || { echo "ERROR: SHA256SUMS 中无 $tarball 条目" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg alpine_version "$alpine_version" --arg sha256_loong64 "$sha256_loong64" \
    '{version: $version, alpine_version: $alpine_version, sha256_loong64: $sha256_loong64}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ nats $VERSION: sha256=$sha256_loong64" >&2

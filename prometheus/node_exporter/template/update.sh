#!/usr/bin/env bash
# prometheus/node_exporter/template/update.sh
# 接收完整版本号（如 1.13.1），校验 loong64 发行资产可下载，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.13.1)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像引用（集中管理）：运行基座按 sha256 摘要固定（与 container-ci 旧流水线一致）
alpine_version="3.24"
busybox_ref="prometheus/busybox@sha256:d3544d02a3ca457941691389d31d05c80f2cd1547b7f0f0d6147d0850c4d65e3"

asset_url="https://github.com/loongarch64-releases/node_exporter/releases/download/${VERSION}/node_exporter-${VERSION}.linux-loong64.tar.gz"
wget --quiet --spider "$asset_url" || {
    echo "ERROR: loong64 发行资产不存在: $asset_url" >&2
    exit 1
}

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg alpine_version "$alpine_version" --arg busybox_ref "$busybox_ref" \
    '{version: $version, alpine_version: $alpine_version, busybox_ref: $busybox_ref}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ node_exporter $VERSION: loong64 资产可用" >&2

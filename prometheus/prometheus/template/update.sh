#!/usr/bin/env bash
# prometheus/prometheus/template/update.sh
# 接收完整版本号（如 3.17.0），校验 loong64 发行资产可下载，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 3.17.0)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本/引用（集中管理）
alpine_version="3.24"        # 对齐仓库统一版本
busybox_ref="prometheus/busybox:glibc-1.37.0"        # LoongSon 维护的 glibc busybox 运行基座
distroless_ref="distroless/static-debian12:latest"  # LoongSon 维护的 distroless 运行基座

# 「可构建」判据：loong64 发行资产真实存在（避免上游已发版而资产 404，见 docs/02 2026-11-05）
asset_url="https://github.com/loongarch64-releases/prometheus/releases/download/${VERSION}/prometheus-${VERSION}.linux-loong64.tar.gz"
wget --quiet --spider "$asset_url" || {
    echo "ERROR: loong64 发行资产不存在: $asset_url" >&2
    exit 1
}

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg alpine_version "$alpine_version" \
    --arg busybox_ref "$busybox_ref" --arg distroless_ref "$distroless_ref" \
    '{version: $version, alpine_version: $alpine_version, busybox_ref: $busybox_ref, distroless_ref: $distroless_ref}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ prometheus $VERSION: loong64 资产可用" >&2

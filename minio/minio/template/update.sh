#!/usr/bin/env bash
# minio/minio/template/update.sh
# 接收版本号（RELEASE.* 形式），探测配套 mc 版本并生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 RELEASE.2025-06-13T11-33-47Z)}"
[[ "$VERSION" =~ ^RELEASE\.[0-9T:-]+Z$ ]] || { echo "ERROR: Invalid version: $VERSION (expected RELEASE.*)" >&2; exit 1; }

# 基础镜像版本（集中管理；Debian 统一 forky 为 loong64 硬约束，上游为 debian:trixie-slim）
debian_version="forky"

git ls-remote --tags https://github.com/minio/minio.git "refs/tags/$VERSION" | grep -q . \
    || { echo "ERROR: minio/minio 无 tag $VERSION" >&2; exit 1; }

# 构建期工具 mc 取 minio/mc 最新 RELEASE tag（与 container-ci 旧流水线探测逻辑一致）
mc_version=$(git ls-remote --tags https://github.com/minio/mc.git \
    | cut -d'/' -f3- | cut -d'^' -f1 | grep '^RELEASE\.' | sort -rV | head -1)
[[ -n "$mc_version" ]] || { echo "ERROR: 无法探测 minio/mc 版本" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg mc_version "$mc_version" --arg debian_version "$debian_version" \
    '{version: $version, mc_version: $mc_version, debian_version: $debian_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ minio $VERSION: mc=$mc_version" >&2

#!/usr/bin/env bash
# minio/mc/template/update.sh
# 接收版本号（RELEASE.* 形式，如 RELEASE.2025-06-13T11-33-47Z），生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 RELEASE.2025-06-13T11-33-47Z)}"
[[ "$VERSION" =~ ^RELEASE\.[0-9T:-]+Z$ ]] || { echo "ERROR: Invalid version: $VERSION (expected RELEASE.*)" >&2; exit 1; }

# 基础镜像版本（集中管理；Debian 统一 forky 为 loong64 硬约束，上游 final 为 scratch 可不动）
debian_version="forky"

# 「可构建」判据：minio/mc 的 tag 真实存在（源码构建按 tag 检出）
git ls-remote --tags https://github.com/minio/mc.git "refs/tags/$VERSION" | grep -q . \
    || { echo "ERROR: minio/mc 无 tag $VERSION" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg debian_version "$debian_version" \
    '{version: $version, debian_version: $debian_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ mc $VERSION: tag 可用" >&2

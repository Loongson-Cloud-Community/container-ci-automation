#!/usr/bin/env bash
# library/zookeeper/template/update.sh
# 接收完整版本号（如 3.9.4），校验发行包可下载，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 3.9.4)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理）：上游 openjdk:17 → 本地 library/eclipse-temurin（见 AGENTS.md）
java_version="17"

# 「可构建」判据：Apache 发行包真实存在
asset_url="https://dlcdn.apache.org/zookeeper/zookeeper-${VERSION}/apache-zookeeper-${VERSION}-bin.tar.gz"
wget --quiet --spider "$asset_url" \
    || wget --quiet --spider "https://archive.apache.org/dist/zookeeper/zookeeper-${VERSION}/apache-zookeeper-${VERSION}-bin.tar.gz" \
    || { echo "ERROR: 发行包不存在（dlcdn 与 archive 均无）: zookeeper-$VERSION" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg java_version "$java_version" \
    '{version: $version, java_version: $java_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ zookeeper $VERSION: 发行包可用" >&2

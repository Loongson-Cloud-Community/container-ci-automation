#!/usr/bin/env bash
# library/neo4j/template/update.sh
# 接收完整版本号（如 5.26.35）。组装构建上下文并生成 versions.json：
#   - local-package 辅助脚本按 neo4j/docker-neo4j 的 docker-image-src/{分支} 目录取（1:1）
#   - 社区版 tarball 走 loongarch64-releases（上游官方无 loong64 构建）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 5.26.35)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

major="${VERSION%%.*}"
debian_version="forky"

# JDK 映射（大版本扩展时在此补行；本地 library/eclipse-temurin 仅 jdk 8/17/21/25）
case "$major" in
    5) jdk_ver="21" ;;
    *) echo "ERROR: 大版本 $major 无 JDK 映射（4.x 需 jdk11，本地无 11 线，见 AGENTS.md）" >&2; exit 1 ;;
esac

neo4j_edition="community"
neo4j_tarball="neo4j-community-${VERSION}-SNAPSHOT-unix.tar.gz"
neo4j_uri="https://github.com/loongarch64-releases/neo4j/releases/download/${VERSION}/${neo4j_tarball}"
wget --quiet --spider "$neo4j_uri" || { echo "ERROR: loong64 tarball 不存在: $neo4j_uri" >&2; exit 1; }

# local-package 辅助脚本：上游 docker-image-src/{分支}/coredb + common（分支规则同 container-ci）
if (( major < 5 )); then branch="${VERSION%.*}"; else branch="$major"; fi
TMP_DIR="$(mktemp -d)"; trap 'rm -rf "$TMP_DIR"' EXIT
git clone -q https://github.com/neo4j/docker-neo4j.git "$TMP_DIR/up"
out_dir="../dockerfiles/$VERSION/community/local-package"
rm -rf "$out_dir"; mkdir -p "$out_dir"
cp "$TMP_DIR/up/docker-image-src/$branch/coredb/"*.sh "$TMP_DIR/up/docker-image-src/$branch/coredb/"*.json "$out_dir/"
cp "$TMP_DIR/up/docker-image-src/common/"* "$out_dir/"
[[ -f "$out_dir/docker-entrypoint.sh" ]] || { echo "ERROR: local-package 缺 docker-entrypoint.sh（上游目录结构变化？）" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg jdk_ver "$jdk_ver" --arg debian_version "$debian_version" \
    --arg neo4j_tarball "$neo4j_tarball" --arg neo4j_edition "$neo4j_edition" --arg neo4j_uri "$neo4j_uri" \
    '{version: $version, jdk_ver: $jdk_ver, debian_version: $debian_version,
      neo4j_tarball: $neo4j_tarball, neo4j_edition: $neo4j_edition, neo4j_uri: $neo4j_uri}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json
echo "✓ neo4j $VERSION: jdk=$jdk_ver, tarball=$neo4j_tarball" >&2

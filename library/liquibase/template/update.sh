#!/usr/bin/env bash
# library/liquibase/template/update.sh
# 接收完整版本号（如 5.0.5），取发行包校验和（本地下载计算）与 lpm 版本，生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 5.0.5)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

alpine_version="3.24"   # 对齐仓库统一版本

tarball_url="https://package.liquibase.com/downloads/dockerhub/official/liquibase-${VERSION}.tar.gz"
lpm_repo="https://github.com/loongarch64-releases/liquibase-package-manager"

# 发行包 sha256 本地下载计算（不依赖上游 checksum 文件，同 library/yourls 做法）
TMP_TAR="$(mktemp)"; trap 'rm -f "$TMP_TAR"' EXIT
wget -q -O "$TMP_TAR" "$tarball_url" || { echo "ERROR: 发行包下载失败: $tarball_url" >&2; exit 1; }
lb_sha256="$(sha256sum "$TMP_TAR" | cut -d' ' -f1)"

# lpm 取 loongarch64-releases 最新 release（含 loong64 资产的唯一判据来源）
lpm_version="$(gh api "repos/loongarch64-releases/liquibase-package-manager/releases/latest" --jq '.tag_name' | sed 's/^v//')"
[[ -n "$lpm_version" ]] || { echo "ERROR: 无法获取 lpm 版本" >&2; exit 1; }

# 辅助文件取上游 tag 的 docker/ 目录
out_dir="../dockerfiles/$VERSION/alpine"
rm -rf "$out_dir"; mkdir -p "$out_dir"
TMP_DIR="$(mktemp -d)"; trap 'rm -f "$TMP_TAR"; rm -rf "$TMP_DIR"' EXIT
git clone --depth 1 -q --branch "v$VERSION" https://github.com/liquibase/liquibase.git "$TMP_DIR/up" \
    || { echo "ERROR: 上游无 tag v$VERSION" >&2; exit 1; }
cp "$TMP_DIR/up/docker/docker-entrypoint.sh" "$TMP_DIR/up/docker/liquibase.docker.properties" "$out_dir/"

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg lb_sha256 "$lb_sha256" --arg lpm_version "$lpm_version" \
    --arg alpine_version "$alpine_version" \
    '{version: $version, lb_sha256: $lb_sha256, lpm_version: $lpm_version, alpine_version: $alpine_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ liquibase $VERSION: lb_sha256=$lb_sha256, lpm=$lpm_version" >&2

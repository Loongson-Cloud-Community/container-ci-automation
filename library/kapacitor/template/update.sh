#!/usr/bin/env bash
# library/kapacitor/template/update.sh
# 接收完整版本号（如 1.8.4），取 influxdata-docker 对应版本线的辅助文件并生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.8.4)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理；对齐仓库统一版本，上游为 alpine:latest）
alpine_version="3.24"

# 「可构建」判据：loong64 发行包真实存在
asset_url="https://github.com/loongarch64-releases/kapacitor/releases/download/${VERSION}/kapacitor-${VERSION}_linux_loong64.tar.gz"
wget --quiet --spider "$asset_url" || { echo "ERROR: loong64 发行包不存在: $asset_url" >&2; exit 1; }

# 辅助文件（entrypoint / 配置）取自 influxdata-docker 对应版本线目录
out_dir="../dockerfiles/$VERSION/alpine"
rm -rf "$out_dir"; mkdir -p "$out_dir"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
git clone --depth 1 -q https://github.com/influxdata/influxdata-docker.git "$TMP_DIR/influxdata-docker"
cp -r "$TMP_DIR/influxdata-docker/kapacitor/${VERSION%.*}/alpine/." "$out_dir/"
chmod +x "$out_dir"/*.sh 2>/dev/null || true

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg alpine_version "$alpine_version" \
    '{version: $version, alpine_version: $alpine_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ kapacitor $VERSION: 发行包与辅助文件就绪" >&2

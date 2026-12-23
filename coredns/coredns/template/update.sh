#!/usr/bin/env bash
# coredns/coredns/template/update.sh
# 接收完整版本号（如 1.15.0），下载 loong64 预编译二进制并生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.15.0)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理；Debian 统一 forky 为 loong64 硬约束）
debian_version="forky"

binary_url="https://github.com/loongarch64-releases/coredns/releases/download/${VERSION}/coredns"
wget --quiet --spider "$binary_url" || { echo "ERROR: loong64 二进制不存在: $binary_url" >&2; exit 1; }

out_dir="../dockerfiles/$VERSION/debian"
rm -rf "$out_dir"; mkdir -p "$out_dir"
wget -q -O "$out_dir/coredns" "$binary_url"

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg debian_version "$debian_version" \
    '{version: $version, debian_version: $debian_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ coredns $VERSION: loong64 二进制就绪" >&2

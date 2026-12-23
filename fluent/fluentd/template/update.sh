#!/usr/bin/env bash
# fluent/fluentd/template/update.sh
# 接收完整版本号（如 1.20.1），从上游 fluentd-docker-image 对应版本线提取：
#   - Ruby 版本线（FROM ruby:X.Y）与 gem 安装段（{BLOCK_GEMS}，跟随后续升版）
#   - 辅助文件 entrypoint.sh / fluent.conf
# 并生成 versions.json
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.20.1)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

line="${VERSION%.*}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
git clone --depth 1 -q https://github.com/fluent/fluentd-docker-image.git "$TMP_DIR/upstream"
src="$TMP_DIR/upstream/v$line/debian"
[[ -f "$src/Dockerfile" ]] || { echo "ERROR: 上游无目录 v$line/debian（版本线命名可能变化）" >&2; exit 1; }

ruby_version="$(sed -n 's/^FROM ruby:\([0-9]\+\)\..*/\1/p' "$src/Dockerfile")"
[[ -n "$ruby_version" ]] || { echo "ERROR: 无法从上游 Dockerfile 解析 ruby 版本线" >&2; exit 1; }

# gem 安装段（原样注入 {BLOCK_GEMS}），跟随上游每版本的 gem 升版
block_gems="$(sed -n '/ && gem install oj/,/ && unset MAKEFLAGS/{ /unset MAKEFLAGS/d; p }' "$src/Dockerfile" | sed '$ s/ \\$//')"
[[ -n "$block_gems" ]] || { echo "ERROR: 无法从上游 Dockerfile 提取 gem 安装段" >&2; exit 1; }

out_dir="../dockerfiles/$VERSION/debian"
rm -rf "$out_dir"; mkdir -p "$out_dir"
cp "$src/entrypoint.sh" "$src/fluent.conf" "$out_dir/"

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg ruby_version "$ruby_version" \
    --arg block_gems "$block_gems" '{version: $version, ruby_version: $ruby_version, block_gems: $block_gems}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ fluentd $VERSION: ruby=$ruby_version，gem 段与辅助文件就绪" >&2

#!/usr/bin/env bash
# docker/dockerfile/template/update.sh
# 接收完整版本号（如 1.27.0 或 1.27.0-labs）。上游 = moby/buildkit 的 dockerfile/X.Y.Z tag
# （dockerfile 前端发布 tag）。构建上下文 = 该 tag 的源码克隆（Dockerfile 构建期用 git describe 取版本，
# 不能剥离 .git）。容器化基线 = container-ci scripts/modify.py 的补丁集固化（见 AGENTS.md 改动清单）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.27.0)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-labs)?$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

tag="dockerfile/$VERSION"
out_dir="../dockerfiles/$VERSION/default"
rm -rf "$out_dir"; mkdir -p "$out_dir"

git clone -q --depth 1 --branch "$tag" https://github.com/moby/buildkit.git "$out_dir" \
    || { echo "ERROR: 上游无 tag $tag" >&2; exit 1; }

src="$out_dir/frontend/dockerfile/cmd/dockerfile-frontend/Dockerfile"
[[ -f "$src" ]] || { echo "ERROR: 上游缺 dockerfile-frontend/Dockerfile（结构变化？）" >&2; exit 1; }

# GO_VERSION 跟随上游声明（不硬编码）
go_version="$(sed -n -E 's/^ARG GO_VERSION=([0-9.]+)$/\1/p' "$src" | head -1)"
[[ -n "$go_version" ]] || { echo "ERROR: 无法从上游 Dockerfile 解析 GO_VERSION" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg go_version "$go_version" \
    '{version: $version, go_version: $go_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ dockerfile $VERSION: 源码上下文就绪（go=$go_version）" >&2

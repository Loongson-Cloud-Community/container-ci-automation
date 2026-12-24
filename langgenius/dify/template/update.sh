#!/usr/bin/env bash
# langgenius/dify/template/update.sh
# 接收完整版本号（如 1.21.0）。组装 web / api 两个变体的源码构建上下文：
#   - 源码 tag tarball（构建上下文 = 完整源码树，web/api 的 COPY 路径按根上下文假设）
#   - container-ci 补丁集固化为 vendored 引擎：dockerfile-maker.sh（Dockerfile 补丁）+ patch.sh（源码补丁 + loong64 .so）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.21.0)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

src_url="https://github.com/langgenius/dify/archive/refs/tags/${VERSION}.tar.gz"
wget --quiet --spider "$src_url" || { echo "ERROR: 源码 tag tarball 不存在: $src_url" >&2; exit 1; }

WORK_DIR="$(mktemp -d)"; trap 'rm -rf "$WORK_DIR"' EXIT
cp dockerfile-maker.sh api-dockerfile.template patch.sh "$WORK_DIR/"
wget -q -O "$WORK_DIR/$VERSION-src.tar.gz" "$src_url"
# 先解包以便解析元数据（maker 内部会再次解包，幂等）
mkdir -p "$WORK_DIR/$VERSION"
tar -xzf "$WORK_DIR/$VERSION-src.tar.gz" -C "$WORK_DIR/$VERSION" --strip-components=1

# Python 版本线跟随上游声明（dify 1.21 起为 3.13，不能硬编码）
PYTHON_MINOR="$(sed -n -E 's/^requires-python *= *"?(==|~=|>=|<=)?([0-9]+\.[0-9]+).*/\2/p' "$WORK_DIR/$VERSION/api/pyproject.toml" 2>/dev/null | head -1)"
[[ -n "$PYTHON_MINOR" ]] || { echo "ERROR: 无法从上游 api/pyproject.toml 解析 Python 版本线" >&2; exit 1; }
export PYTHON_MINOR
sed -i "s/{PYTHON_MINOR}/$PYTHON_MINOR/g" api-dockerfile.template

( cd "$WORK_DIR" && bash dockerfile-maker.sh "$VERSION" ) \
    || { echo "ERROR: dockerfile-maker.sh 失败（上游结构变化？）" >&2; exit 1; }
( cd "$WORK_DIR" && bash patch.sh "$VERSION" ) \
    || { echo "ERROR: patch.sh 失败（上游依赖版本变化？）" >&2; exit 1; }

for variant in web api; do
    out_dir="../dockerfiles/$VERSION/$variant"
    rm -rf "$out_dir"; mkdir -p "$out_dir"
    cp -r "$WORK_DIR/$VERSION/." "$out_dir/"
    # 组件 Dockerfile 置于上下文根（build.py 约定 root/Dockerfile；COPY 路径保持根上下文形态）
    mv "$out_dir/$variant/Dockerfile" "$out_dir/Dockerfile"
    [[ -f "$out_dir/Dockerfile" ]] || { echo "ERROR: $variant 缺 Dockerfile" >&2; exit 1; }
done

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" '{version: $version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json
echo "✓ dify $VERSION: web/api 上下文就绪（补丁集已应用）" >&2

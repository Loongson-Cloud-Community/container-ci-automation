#!/usr/bin/env bash
# langgenius/dify-sandbox/template/update.sh
# 接收完整版本号（如 0.2.15），组装构建上下文到 ../dockerfiles/{version}/{variant}/
#   - 上游仓库的 conf / dependencies / docker 文件（按 tag 取）
#   - loong64 预编译入口（env / main）
# （直下模式；模板为 >0.2.12 的构建定义，旧版本分支不再迁移，见 AGENTS.md）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 0.2.15)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

ORG=langgenius
PROJ=dify-sandbox

out_dir="../dockerfiles/$VERSION/default"
rm -rf "$out_dir"
mkdir -p "$out_dir/conf" "$out_dir/dependencies" "$out_dir/docker"

for f in conf/config.yaml dependencies/python-requirements.txt docker/entrypoint.sh; do
    curl -fsSL -o "$out_dir/$f" "https://raw.githubusercontent.com/$ORG/$PROJ/$VERSION/$f" \
        || { echo "ERROR: 上游文件获取失败（tag $VERSION 可能不存在）: $f" >&2; exit 1; }
done

base="https://github.com/loongarch64-releases/dify-sandbox/releases/download/$VERSION"
wget --quiet --spider "$base/main" || { echo "ERROR: loong64 资产不存在: $base/main" >&2; exit 1; }
wget -q -O "$out_dir/env" "$base/env"
wget -q -O "$out_dir/main" "$base/main"

cp Dockerfile-default.template "$out_dir/Dockerfile"

echo "✓ dify-sandbox $VERSION: 构建上下文已就绪" >&2

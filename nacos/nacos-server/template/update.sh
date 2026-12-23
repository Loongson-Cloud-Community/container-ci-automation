#!/usr/bin/env bash
# nacos/nacos-server/template/update.sh
# 接收完整版本号（如 2.5.1），克隆上游 nacos-docker（tag 即构建上下文），
# 并用本地模板覆盖 build/Dockerfile（loong64 构建定义），输出到 ../dockerfiles/{version}/{variant}/
# （直下模式；构建上下文为上游仓库根，Dockerfile 落位在上下文根，COPY/ADD 路径与上游一致）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 2.5.1)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理）：OpenJDK 17 → 本地 library/eclipse-temurin（见 AGENTS.md 改动清单）
java_version="17"

UPSTREAM_REPO="https://github.com/nacos-group/nacos-docker.git"
out_dir="../dockerfiles/$VERSION/default"
rm -rf "$out_dir"

# tag 不存在时克隆显式失败（即「可构建」判据）
git clone --depth 1 --quiet --branch "v$VERSION" "$UPSTREAM_REPO" "$out_dir" 2>/dev/null \
    || git clone --depth 1 --quiet --branch "$VERSION" "$UPSTREAM_REPO" "$out_dir" \
    || { echo "ERROR: 上游无 tag v$VERSION / $VERSION" >&2; exit 1; }

sed \
    -e "s/{VERSION}/$VERSION/g" \
    -e "s/{JAVA_VERSION}/$java_version/g" \
    Dockerfile-default.template > "$out_dir/build/Dockerfile"
cp "$out_dir/build/Dockerfile" "$out_dir/Dockerfile"
if grep -qE '\{(VERSION|JAVA_VERSION)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi

echo "✓ nacos-server $VERSION: 构建上下文已就绪" >&2

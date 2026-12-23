#!/usr/bin/env bash
# prometheus-operator/prometheus-operator/template/update.sh
# 接收完整版本号（如 0.85.0），克隆上游源码（构建上下文）并落位构建 Dockerfile，
# 输出到 ../dockerfiles/{version}/{variant}/
# （源码直下模式：go/make 在 Dockerfile 内完成，apply-templates.sh 为空操作）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 0.85.0)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 运行基座引用（集中管理）：LoongSon 维护的 glibc busybox
busybox_ref="prometheus/busybox:glibc-1.37.0"

UPSTREAM_REPO="https://github.com/prometheus-operator/prometheus-operator.git"
out_dir="../dockerfiles/$VERSION/busybox"

rm -rf "$out_dir"
mkdir -p "$out_dir"

# tag 不存在时 git clone 显式失败（即「可构建」判据）
git clone --depth 1 --quiet --branch "v$VERSION" "$UPSTREAM_REPO" "$out_dir"

# 构建 Dockerfile 覆盖上游源码内的同名文件（上游 Dockerfile 不面向 loong64）
cp Dockerfile-busybox.template "$out_dir/Dockerfile"
sed -i "s|{BUSYBOX_REF}|$busybox_ref|g" "$out_dir/Dockerfile"
if grep -qE '\{BUSYBOX_REF\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2
    exit 1
fi

echo "✓ prometheus-operator $VERSION: 源码上下文 + 构建 Dockerfile 已就绪" >&2

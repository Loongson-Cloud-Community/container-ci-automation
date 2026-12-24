#!/usr/bin/env bash
# library/znc/template/update.sh
# 接收完整版本号（如 1.10.0），从上游 znc/znc 对应 tag 提取 docker/slim 与 docker/full 构建上下文，
# 做基础镜像适配后输出到 dockerfiles/{version}/{variant}/（erlang 直下模式，apply-templates.sh 为空操作）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.10.0)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

alpine_version="3.24"   # 对齐仓库统一版本

TMP_DIR="$(mktemp -d)"; trap 'rm -rf "$TMP_DIR"' EXIT
git clone -q --depth 1 --branch "znc-$VERSION" https://github.com/znc/znc.git "$TMP_DIR/up" \
    || { echo "ERROR: 上游无 tag znc-$VERSION" >&2; exit 1; }
git -C "$TMP_DIR/up" submodule update -q --init --recursive

for variant in slim full; do
    out_dir="../dockerfiles/$VERSION/$variant"
    rm -rf "$out_dir"; mkdir -p "$out_dir"
    cp -r "$TMP_DIR/up/docker/$variant/." "$out_dir/"
    [[ -f "$out_dir/Dockerfile" ]] || { echo "ERROR: $variant 缺 Dockerfile（上游结构变化？）" >&2; exit 1; }
done

# 基础镜像适配（值集中在本脚本变量；full 变体 FROM 本项目 slim 镜像，构建顺序=config.yml 变体顺序）
sed -i -E "s|^FROM alpine:.*$|FROM alpine:$alpine_version|" ../dockerfiles/$VERSION/slim/Dockerfile
sed -i -E "s|^FROM znc:slim$|FROM library/znc:$VERSION-slim|" ../dockerfiles/$VERSION/full/Dockerfile
grep -q "^FROM alpine:$alpine_version" ../dockerfiles/$VERSION/slim/Dockerfile || { echo "ERROR: slim FROM 适配失败" >&2; exit 1; }
grep -q "^FROM library/znc:$VERSION-slim" ../dockerfiles/$VERSION/full/Dockerfile || { echo "ERROR: full FROM 适配失败" >&2; exit 1; }
echo "✓ znc $VERSION: slim/full 上下文就绪" >&2

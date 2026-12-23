#!/usr/bin/env bash
# library/logstash/template/update.sh
# 接收完整版本号（如 9.2.1），按 env2yaml 实现方式（go / java）组装构建上下文
# 到 ../dockerfiles/{version}/{variant}/（直下模式）：
#   env2yaml 基于 go   → 取 elastic/logstash 源码树 docker/data/logstash + Dockerfile-env2yaml-go
#   env2yaml 基于 java → 取 elastic/dockerfiles v{version} 的 logstash 目录 + Dockerfile-env2yaml-java
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 9.2.1)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理；Debian 统一 forky 为 loong64 硬约束，上游为 debian:14-slim）
debian_version="forky"

# 「可构建」判据：loong64 发行包真实存在
asset_url="https://github.com/loongarch64-releases/logstash/releases/download/${VERSION}/logstash-${VERSION}-linux-loong64.tar.gz"
wget --quiet --spider "$asset_url" || { echo "ERROR: loong64 发行包不存在: $asset_url" >&2; exit 1; }

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
out_dir="../dockerfiles/$VERSION/debian"
rm -rf "$out_dir"; mkdir -p "$out_dir"

# 优先按 java 版 env2yaml 取 elastic/dockerfiles 成品目录
git clone -q --depth 1 -b "v$VERSION" https://github.com/elastic/dockerfiles.git "$TMP_DIR/dockerfiles" || true
if [[ -d "$TMP_DIR/dockerfiles/logstash/env2yaml/lib" ]]; then
    cp -r "$TMP_DIR/dockerfiles/logstash/." "$out_dir/"
    template="Dockerfile-env2yaml-java.template"
elif git clone -q --depth 1 -b "v$VERSION" https://github.com/elastic/logstash.git "$TMP_DIR/logstash"; then
    cp -r "$TMP_DIR/logstash/docker/data/logstash/." "$out_dir/"
    template="Dockerfile-env2yaml-go.template"
else
    echo "ERROR: 上游无 v$VERSION tag（elastic/dockerfiles 与 elastic/logstash 均不可用）" >&2
    exit 1
fi

sed \
    -e "s/{VERSION}/$VERSION/g" \
    -e "s/{DEBIAN_VERSION}/$debian_version/g" \
    "$template" > "$out_dir/Dockerfile"
if grep -qE '\{(VERSION|DEBIAN_VERSION)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi

echo "✓ logstash $VERSION: 构建上下文已就绪（模板 $template）" >&2

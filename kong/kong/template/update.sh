#!/usr/bin/env bash
# kong/kong/template/update.sh
# 接收完整版本号（如 3.12.0），下载上游 entrypoint 并渲染构建上下文
# 到 ../dockerfiles/{version}/{variant}/（直下模式）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 3.12.0)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理；Debian 统一 forky 为 loong64 硬约束）
debian_version="forky"

# 「可构建」判据：loong64 deb 资产真实存在
deb_url="https://github.com/loongarch64-releases/kong/releases/download/${VERSION}/kong_${VERSION}_loongarch64.deb"
wget --quiet --spider "$deb_url" || { echo "ERROR: loong64 deb 资产不存在: $deb_url" >&2; exit 1; }

out_dir="../dockerfiles/$VERSION/debian"
rm -rf "$out_dir"; mkdir -p "$out_dir"

# entrypoint 跟随上游 docker-kong 对应 tag（1:1）
curl -fsSL -o "$out_dir/docker-entrypoint.sh" \
    "https://raw.githubusercontent.com/Kong/docker-kong/${VERSION}/docker-entrypoint.sh"
chmod +x "$out_dir/docker-entrypoint.sh"

sed \
    -e "s/{VERSION}/$VERSION/g" \
    -e "s/{DEBIAN_VERSION}/$debian_version/g" \
    Dockerfile-debian.template > "$out_dir/Dockerfile"
if grep -qE '\{(VERSION|DEBIAN_VERSION)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi

echo "✓ kong $VERSION: 构建上下文已就绪" >&2

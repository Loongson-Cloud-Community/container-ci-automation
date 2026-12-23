#!/usr/bin/env bash
# grafana/pyroscope/template/update.sh
# 接收完整版本号（如 1.13.2），下载 loong64 二进制与默认配置，输出构建上下文
# 到 ../dockerfiles/{version}/{variant}/（直下模式，apply-templates.sh 为空操作）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.13.2)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本/引用（集中管理）
debian_version="forky"                              # Debian 统一 forky（loong64 硬约束）
distroless_ref="distroless/static-debian12:latest"  # LoongSon 维护的 distroless 运行基座

base="https://github.com/loongarch64-releases/pyroscope/releases/download/v${VERSION}"
out_dir="../dockerfiles/$VERSION/distroless"
rm -rf "$out_dir"; mkdir -p "$out_dir"

# 「可构建」判据：loong64 二进制真实存在
wget --quiet --spider "$base/pyroscope" || { echo "ERROR: loong64 资产不存在: $base/pyroscope" >&2; exit 1; }
wget -q -O "$out_dir/pyroscope" "$base/pyroscope"
wget -q -O "$out_dir/profilecli" "$base/profilecli"
curl -fsSL -o "$out_dir/pyroscope.yaml" \
    "https://raw.githubusercontent.com/grafana/pyroscope/v${VERSION}/cmd/pyroscope/pyroscope.yaml"

sed \
    -e "s/{DEBIAN_VERSION}/$debian_version/g" \
    -e "s|{DISTROLESS_REF}|$distroless_ref|g" \
    Dockerfile-distroless.template > "$out_dir/Dockerfile"
if grep -qE '\{(DEBIAN_VERSION|DISTROLESS_REF)\}' "$out_dir/Dockerfile"; then
    echo "ERROR: $out_dir/Dockerfile 有未替换的占位符" >&2; exit 1
fi

echo "✓ pyroscope $VERSION: 构建上下文已就绪" >&2

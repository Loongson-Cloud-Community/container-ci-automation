#!/usr/bin/env bash
# langgenius/dify-plugin-daemon/template/update.sh
# 接收完整版本号（如 0.6.20），组装源码构建上下文并生成 versions.json：
#   - 上游源码（tag tarball，Go 构建上下文）+ uv.toml（pypi 镜像配置）
#   - Go 版本线从上游 docker/local.dockerfile 的 FROM golang:X.Y 解析（跟随后续升版）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 0.6.20)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

debian_version="forky"   # Debian 统一 forky（loong64 硬约束）
uv_version="0.9.9"       # container-ci 固定的 uv 版本（loongnix pypi 源提供）
alpine_version="3.24"    # 对齐仓库统一版本（serverless 变体运行基座）

src_url="https://github.com/langgenius/dify-plugin-daemon/archive/refs/tags/${VERSION}.tar.gz"
TMP_TAR="$(mktemp)"; trap 'rm -f "$TMP_TAR"' EXIT

# 「可构建」判据：源码 tag tarball 可下载
wget -q -O "$TMP_TAR" "$src_url" || { echo "ERROR: 源码包下载失败（tag $VERSION 可能不存在）: $src_url" >&2; exit 1; }

# Go 版本线解析（上游 docker/local.dockerfile 的 FROM golang:X.Y）
golang_version="$(curl -fsSL "https://raw.githubusercontent.com/langgenius/dify-plugin-daemon/${VERSION}/docker/local.dockerfile" \
    | sed -n 's/^FROM golang:\([0-9.]\+\).*/\1/p' | head -1)"
[[ -n "$golang_version" ]] || { echo "ERROR: 无法从上游 local.dockerfile 解析 golang 版本线" >&2; exit 1; }

DOCKERFILES_DIR="../dockerfiles/$VERSION"
for variant in local serverless; do
    out_dir="$DOCKERFILES_DIR/$variant"
    rm -rf "$out_dir"; mkdir -p "$out_dir"
    tar -xzf "$TMP_TAR" -C "$out_dir" --strip-components=1
    cat > "$out_dir/uv.toml" <<'UVTOML'
[[index]]
url = "https://lpypi.loongnix.cn/loongson/pypi/+simple"
default = true
UVTOML
    echo "  $variant 源码上下文 → $out_dir" >&2
done

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg golang_version "$golang_version" \
    --arg debian_version "$debian_version" --arg uv_version "$uv_version" --arg alpine_version "$alpine_version" \
    '{version: $version, golang_version: $golang_version, debian_version: $debian_version, uv_version: $uv_version, alpine_version: $alpine_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ dify-plugin-daemon $VERSION: golang=$golang_version" >&2

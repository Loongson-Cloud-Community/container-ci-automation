#!/usr/bin/env bash
# openresty/openresty/template/update.sh
# 接收完整版本号（如 1.31.9.1）。从上游 openresty/docker-openresty 对应 tag 提取：
#   - 版本元数据（RESTY_* ARG 值，跟随上游每版本，不硬编码）→ versions.json
#   - 辅助文件 nginx.conf / nginx.vh.default.conf（1:1）
# 「可构建」判据 = loongarch64-sources 重打包源码资产存在（上游官方源不含 loong64 修复）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.31.9.1)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION（openresty 为四段版本）" >&2; exit 1; }

src_url="https://github.com/loongarch64-sources/openresty/releases/download/v${VERSION}/openresty-${VERSION}.tar.gz"
wget --quiet --spider "$src_url" || { echo "ERROR: loong64 源码资产不存在: $src_url" >&2; exit 1; }

# 上游 tag 取 {version} 后缀最大者（如 1.31.9.1-1）
up_tag="$(git ls-remote --tags https://github.com/openresty/docker-openresty.git \
    | cut -d'/' -f3- | cut -d'^' -f1 \
    | grep -E "^${VERSION//./\\.}(-[0-9]+)?$" | sort -t- -k2 -n | tail -1)"
[[ -n "$up_tag" ]] || { echo "ERROR: 上游无 $VERSION 的 tag" >&2; exit 1; }

TMP_DIR="$(mktemp -d)"; trap 'rm -rf "$TMP_DIR"' EXIT
git clone -q --depth 1 --branch "$up_tag" https://github.com/openresty/docker-openresty.git "$TMP_DIR/up"
src="$TMP_DIR/up/alpine/Dockerfile"
[[ -f "$src" && -f "$TMP_DIR/up/alpine/Dockerfile.fat" ]] || { echo "ERROR: 上游 alpine/ 结构变化？" >&2; exit 1; }

arg() { sed -n -E "s/^ARG $1=\"?([^\"]*)\"?$/\1/p" "$src" | head -1; }
resty_version="$(arg RESTY_VERSION)"
[[ "$resty_version" == "$VERSION" ]] || { echo "ERROR: 上游 RESTY_VERSION=$resty_version 与请求 $VERSION 不符" >&2; exit 1; }
alpine_version="3.24"   # 仓库统一版本（覆盖上游 pin，同 library/haproxy 先例）
openssl_version="$(arg RESTY_OPENSSL_VERSION)"
openssl_patch_version="$(arg RESTY_OPENSSL_PATCH_VERSION)"
pcre_version="$(arg RESTY_PCRE_VERSION)"
pcre_sha256="$(arg RESTY_PCRE_SHA256)"
for v in openssl_version pcre_version pcre_sha256; do
    [[ -n "${!v}" ]] || { echo "ERROR: 无法解析 ${v}（上游 ARG 改名？）" >&2; exit 1; }
done

for variant in alpine fat; do
    out_dir="../dockerfiles/$VERSION/$variant"
    rm -rf "$out_dir"; mkdir -p "$out_dir"
    cp "$TMP_DIR/up/nginx.conf" "$TMP_DIR/up/nginx.vh.default.conf" "$out_dir/"
done

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg alpine_version "$alpine_version" \
    --arg openssl_version "$openssl_version" --arg openssl_patch_version "$openssl_patch_version" \
    --arg pcre_version "$pcre_version" --arg pcre_sha256 "$pcre_sha256" \
    '{version: $version, alpine_version: $alpine_version, openssl_version: $openssl_version,
      openssl_patch_version: $openssl_patch_version, pcre_version: $pcre_version, pcre_sha256: $pcre_sha256}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json
echo "✓ openresty $VERSION（上游 tag $up_tag）: alpine=$alpine_version, openssl=$openssl_version, pcre=$pcre_version" >&2

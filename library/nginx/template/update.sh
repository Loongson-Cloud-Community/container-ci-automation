#!/usr/bin/env bash
# library/nginx/template/update.sh
# 接收完整版本号（如 1.31.10）。版本元数据以 nginx/pkg-oss 的 tag（X.Y.Z-N）为唯一判据：
#   - N（包修订号）→ PKG_RELEASE / DYNPKG_RELEASE / NJS_RELEASE
#   - njs / otel 版本从 pkg-oss tag 内的 contrib/src/*/version 提取（跟随后续升版，不硬编码）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 1.31.10)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

# 基础镜像版本（集中管理；Debian 统一 forky 为 loong64 硬约束，alpine 对齐仓库统一 3.24）
debian_version="forky"
alpine_version="3.24"

# pkg-oss tag（X.Y.Z-N）：取该版本的最新 N
pkg_oss_tag="$(gh api repos/nginx/pkg-oss/tags --jq '.[].name' \
    | grep -E "^${VERSION//./\\.}-[0-9]+$" | sort -t- -k2 -n | tail -1)"
[[ -n "$pkg_oss_tag" ]] || { echo "ERROR: nginx/pkg-oss 无 $VERSION 的 tag（该版本不支持构建）" >&2; exit 1; }

# 「可构建」判据：pkg-oss 源码包真实存在
tarball_url="https://github.com/nginx/pkg-oss/archive/${pkg_oss_tag}.tar.gz"
wget --quiet --spider "$tarball_url" || { echo "ERROR: pkg-oss 源码包不存在: $tarball_url" >&2; exit 1; }

# njs / otel 版本取 pkg-oss tag 内版本文件（上游每版本的权威元数据）
fetch_meta() {
    curl -fsSL "https://raw.githubusercontent.com/nginx/pkg-oss/refs/tags/${pkg_oss_tag}/contrib/src/$1/version" \
        | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1
}
njs_version="$(fetch_meta njs)"; [[ -n "$njs_version" ]] || { echo "ERROR: 无法获取 njs 版本" >&2; exit 1; }
otel_version="$(fetch_meta nginx-otel)"; [[ -n "$otel_version" ]] || { echo "ERROR: 无法获取 otel 版本" >&2; exit 1; }

# 包修订号 N 与各系列后缀（deb 系带 ~codename，同上游 get_packagever）
pkg_n="${pkg_oss_tag##*-}"
pkg_release="${pkg_n}~${debian_version}"     # debian 系
pkg_release_alpine="${pkg_n}"                # alpine 系

# 辅助文件（entrypoint 脚本）：上游约定 debian / alpine-slim 上下文携带，派生变体自基础镜像继承
for v in debian alpine-slim; do
    mkdir -p "../dockerfiles/$VERSION/$v"
    cp entrypoint/*.sh entrypoint/*.envsh "../dockerfiles/$VERSION/$v/"
done

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n \
    --arg version "$VERSION" --arg pkg_oss_tag "$pkg_oss_tag" \
    --arg njs_version "$njs_version" --arg otel_version "$otel_version" \
    --arg pkg_release "$pkg_release" --arg pkg_release_alpine "$pkg_release_alpine" \
    --arg debian_version "$debian_version" --arg alpine_version "$alpine_version" \
    '{version: $version, pkg_oss_tag: $pkg_oss_tag, njs_version: $njs_version, otel_version: $otel_version,
      pkg_release: $pkg_release, pkg_release_alpine: $pkg_release_alpine,
      debian_version: $debian_version, alpine_version: $alpine_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ nginx $VERSION: pkg-oss=$pkg_oss_tag, njs=$njs_version, otel=$otel_version, pkg_release=$pkg_release" >&2

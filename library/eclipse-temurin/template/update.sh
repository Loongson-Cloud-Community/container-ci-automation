#!/usr/bin/env bash
# library/eclipse-temurin/template/update.sh
# 接收版本号（如 21.0.13 / 8.0.504），把该版本的构建元数据写入 versions.json：
#   1. 由版本号反查 Adoptium 的 release_name（共用 version_lib.sh，不再查"最新 GA"——
#      否则传 8.0.504 会拿到 jdk8u512-b09 的资产名去 404）
#   2. 用同一套判据验证源码包与其 .sha256.txt 确实可下载（与 get_versions.sh 同判据）
#   3. 合并写入 versions.json（含基础镜像版本）
#
# 版本是否"可构建"一律以 version_lib.sh 为准；版本号请从 get_versions.sh 取，
# 它只输出已通过源码包验证的版本。
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"
source ./version_lib.sh

VERSION="${1:-}"

if [[ -z "$VERSION" ]]; then
    echo "Usage: $0 <version>"
    echo "Example: $0 21.0.13"
    exit 1
fi

if [[ -f versions.json ]] && [[ -s versions.json ]]; then
    json=$(< versions.json)
else
    json='{}'
fi

# 变体版本（集中管理；loong64 平台硬约束，见 docs/01 关键约束 6/7）
debian_version="forky"   # Debian 统一 forky（替代上游 ubuntu 变体）
alpine_version="3.24"    # 只跟上游最新 alpine

MAJOR="${VERSION%%[!0-9]*}"

# === 版本号 → release_name（共用反查，只认该版本自己对应的 release） ===
release_json_line="$(ga_release_index "$MAJOR" | awk -F'\t' -v v="$VERSION" '$2 == v { print; exit }')"
release_name="$(cut -f1 <<<"$release_json_line")"
openjdk_version="$(cut -f3 <<<"$release_json_line")"
if [[ -z "$release_name" ]]; then
    echo "error: Adoptium $MAJOR 线的 GA 列表中没有版本 $VERSION" >&2
    echo "       请用 get_versions.sh 获取可构建版本" >&2
    exit 1
fi

# === 源码包 sha256（与 get_versions.sh 共用同一判据，验证真实可下载） ===
source_url="$(source_tarball_url "$MAJOR" "$release_name")"
source_sha256="$(fetch_source_sha256 "$source_url" || true)"
if ! [[ "$source_sha256" =~ ^[0-9a-f]{64}$ ]]; then
    echo "error: $VERSION 的源码包未就绪，暂不可构建" >&2
    echo "       asset: ${source_url##*/}" >&2
    echo "       请用 get_versions.sh 获取可构建版本（它只输出源码包已验证的版本）" >&2
    exit 1
fi

# === ENV JAVA_VERSION（与上游 generate_dockerfiles.py 同逻辑） ===
# 8 用 release_name（jdk8u504-b01），其余用 version_data.openjdk_version（去 -LTS）
if [[ "$MAJOR" == 8 ]]; then
    java_version="$release_name"
else
    java_version="jdk-$(printf '%s' "$openjdk_version" | sed 's/-LTS$//')"
fi

echo "  release_name: $release_name" >&2
echo "  java_version: $java_version" >&2
echo "  source_url: $source_url" >&2

# === 构建版本数据 ===
new_data=$(
    jq -n \
        --arg version "$VERSION" \
        --argjson major "$MAJOR" \
        --arg java_version "$java_version" \
        --arg debian_version "$debian_version" \
        --arg alpine_version "$alpine_version" \
        --arg source_url "$source_url" \
        --arg source_sha256 "$source_sha256" \
        '{
            version: $version,
            major: $major,
            java_version: $java_version,
            debian_version: $debian_version,
            alpine_version: $alpine_version,
            source_url: $source_url,
            source_sha256: $source_sha256
        }'
)

# 合并而非替换：条目里可能已有别处写入的字段（如历史条目的 block_arch_case_*），
# 整体赋值会把它们抹掉。+= 对对象是 merge 语义（右覆盖左的同名键，其余保留），
# 条目不存在时 null + $d 也等于 $d。
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] += $d')
echo "$json" | jq -S . > versions.json

echo "Version info saved to versions.json" >&2

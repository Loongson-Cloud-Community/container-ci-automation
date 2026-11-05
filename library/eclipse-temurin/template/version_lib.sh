#!/usr/bin/env bash
# library/eclipse-temurin/template/version_lib.sh
# eclipse-temurin 版本语义共享库 —— get_versions.sh 与 update.sh 必须 source 本文件，
# 共用同一套判据，避免出现「get_versions.sh 报出的版本 update.sh 落不了地」的分裂。
#
# 一个版本「可构建」当且仅当同时满足：
#   1. Adoptium 该主版本线的 GA 列表里存在它（元数据，api.adoptium.net）
#   2. 该 release 的源码包 OpenJDK<N>U-jdk-sources_*.tar.gz 能下载
#   3. 其 .sha256.txt 能下载且是合法 64 位十六进制
# 第 2/3 条必须真的发请求验证：Adoptium 存在「tag 已建、源码包尚未上传」的中间状态
# （实测 8u512、27.0.1 均如此，只有 ppc64le 二进制、没有 sources 资产），
# 只读元数据会报出根本拉不到源码的版本，导致整条流水线在 update.sh 处卡死。
#
# 版本号统一用 semver 去掉 +build 段的形式（8.0.504 / 21.0.13），与上游一致。

ADOPTIUM_API="https://api.adoptium.net/v3"
ADOPTIUM_GH_RELEASES="https://github.com/adoptium/temurin"

# 某主版本线的 GA 列表（Adoptium 上限即 20 条，实测 page_size=100 也只返回 20）
# 每行: release_name<TAB>version(去+build)<TAB>openjdk_version
ga_release_index() {
    curl -fsSL --max-time 30 \
        "$ADOPTIUM_API/assets/feature_releases/$1/ga?page=0&image_type=jdk&os=linux&page_size=20&vendor=eclipse" \
        | jq -r '.[] | "\(.release_name)\t\(.version_data.semver | split("+")[0])\t\(.version_data.openjdk_version // "")"'
}

# 版本号 → release_name（只查元数据；能否构建请另行调 fetch_source_sha256）
# 用法: release_name_for 8 8.0.504   → jdk8u504-b01（找不到输出空）
release_name_for() {
    ga_release_index "$1" | awk -F'\t' -v v="$2" '$2 == v { print $1; exit }'
}

# 版本号 → openjdk_version 字段（非 8 版本线构造 java_version 用）
# 用法: openjdk_version_for 21 21.0.13  → 21.0.13+9
openjdk_version_for() {
    ga_release_index "$1" | awk -F'\t' -v v="$2" '$2 == v { print $3; exit }'
}

# 源码包下载 URL（资产命名规则与上游 generate_dockerfiles.py 一致，已核对 8/11/17/21/25/27）
#   8:   jdk8u504-b01   → OpenJDK8U-jdk-sources_8u504b01.tar.gz
#   其余: jdk-21.0.13+9  → OpenJDK21U-jdk-sources_21.0.13_9.tar.gz
# 用法: source_tarball_url 8 jdk8u504-b01
source_tarball_url() {
    local major="$1" release_name="$2" ver_part asset tag
    if [[ "$major" == 8 ]]; then
        ver_part="${release_name#jdk}"
        ver_part="${ver_part//-/}"
    else
        ver_part="${release_name#jdk-}"
        ver_part="${ver_part//+/_}"
    fi
    asset="OpenJDK${major}U-jdk-sources_${ver_part}.tar.gz"
    tag="${release_name//+/%2B}"
    echo "$ADOPTIUM_GH_RELEASES${major}-binaries/releases/download/${tag}/${asset}"
}

# 取源码包 sha256；资产未就绪（404 等）时返回非 0 且无输出
# 用法: fetch_source_sha256 "$url"   → stdout 输出 64 位十六进制
fetch_source_sha256() {
    local sha
    sha="$(curl -fsSL --max-time 30 "$1.sha256.txt" 2>/dev/null | cut -d' ' -f1 || true)"
    [[ "$sha" =~ ^[0-9a-f]{64}$ ]] || return 1
    echo "$sha"
}

# 核心判据：某主版本线最新「可构建」的 release（元数据 + 源码包实测可下）
# 按 GA 从新到旧逐个验证，取第一个通过的 —— 上游源码包补齐后无需改代码即自动切到新版本。
# 每行: release_name<TAB>version；整条线都不可构建时返回 1
# 用法: latest_buildable_release 8
latest_buildable_release() {
    local major="$1" rn ver url
    while IFS=$'\t' read -r rn ver _; do
        [[ -n "$rn" ]] || continue
        url="$(source_tarball_url "$major" "$rn")"
        fetch_source_sha256 "$url" >/dev/null 2>&1 || continue
        printf '%s\t%s\n' "$rn" "$ver"
        return 0
    done < <(ga_release_index "$major")
    return 1
}

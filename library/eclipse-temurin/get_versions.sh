#!/bin/bash
# library/eclipse-temurin/get_versions.sh
# 输出「可构建版本线」的最新 GA 版本号（每行一个，a.b.c，如 8.0.504 / 21.0.13）
#   版本线 = 上游 LTS + 最新 feature 版（与上游 generate_dockerfiles.py 的 get_supported_versions 同源）
#   版本号 = Adoptium version_data.semver 去掉 +build 段（JDK 8 因此是 8.0.504，上游 tag 习惯写 8u504）
#
# 「可构建」的判据与 update.sh 共用 template/version_lib.sh（source 它，不各自实现）：
#   GA 元数据存在 + 源码包可下载 + .sha256.txt 可下载。
#   这里会真的发请求验证源码包，否则会报出 Adoptium 尚未上传 sources 的版本
#   （实测 8u512、27.0.1 如此），导致 update.sh 处失败、版本落不进 versions.json。
set -eo pipefail

cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"
source ./template/version_lib.sh

# 能在 debian 与 alpine 两个变体上引导编译的主版本交集（按需扩展）
#   11: Debian forky 没有 openjdk-11（Alpine 有）→ debian 变体无法引导编译
#   27: Alpine loongarch64 树没有 openjdk27（Debian 有）→ alpine 变体无法引导编译
#   8/17/21/25 两边都有对应 openjdk-N 引导包
MAJOR_VERSIONS="8 17 21 25"

info="$(curl -fsSL "$ADOPTIUM_API/info/available_releases")"
latest_lts="$(jq -r '.most_recent_lts' <<<"$info")"

# 输出顺序：其余版本线按主版本升序，最新 LTS 放到最后构建——最后构建的版本拿到 latest 标签，
# 与 Docker Hub eclipse-temurin:latest 指向最新 LTS（而非最新 feature 版）保持一致
others=()
newest_lts=""

for major in $MAJOR_VERSIONS; do
    # 只认该线最新一个「源码包确实可下」的 GA（与 update.sh 同判据）
    if ! rel="$(latest_buildable_release "$major")"; then
        echo "warning: 跳过 $major 线（无源码包可用的 GA 版本）" >&2
        continue
    fi
    v="$(awk -F'\t' '{print $2}' <<<"$rel")"
    if [[ -z "$v" || "$v" == "null" ]]; then
        echo "warning: 跳过 $major 线（无 GA 版本）" >&2
        continue
    fi
    if [[ "$major" == "$latest_lts" ]]; then
        newest_lts="$v"
    else
        others+=("$v")
    fi
done

if ((${#others[@]} > 0)); then
    printf '%s\n' "${others[@]}"
fi
if [[ -n "$newest_lts" ]]; then
    echo "$newest_lts"
fi

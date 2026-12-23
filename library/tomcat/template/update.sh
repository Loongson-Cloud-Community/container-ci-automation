#!/usr/bin/env bash
# library/tomcat/template/update.sh
# 接收完整版本号（如 9.0.125），下载上游对应版本线目录各 JDK 变体的成品 Dockerfile，
# 基础镜像替换为本地 library/eclipse-temurin tag 后输出到 ../dockerfiles/{version}/{variant}/
# （erlang 模式：上游按 {X.Y}/jdkN/{temurin-*}/ 提交成品 Dockerfile，无模板渲染）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 9.0.125)}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid version format: $VERSION (expected X.Y.Z)" >&2
    exit 1
fi

# 构建的 JDK 变体（与 config.yml variants 对应，目录名逐字一致）。
# 上游新增 jdk 线（如 jdk26）时需同步 config.yml 与本列表，并确认
# library/eclipse-temurin 提供对应版本线
JDK_VARIANTS="jdk8 jdk17 jdk21 jdk25"

UPSTREAM_REPO="https://github.com/docker-library/tomcat.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 -q "$UPSTREAM_REPO" "$TMP_DIR/upstream"

# 版本线 = 版本号去掉末段（9.0.125 → 9.0），即上游 {X.Y}/ 目录名
line="${VERSION%.*}"
src="$TMP_DIR/upstream/$line"

if [[ ! -d "$src" ]]; then
    echo "ERROR: 上游无版本线目录 $line（$src），版本线命名可能变化" >&2
    exit 1
fi

DOCKERFILES_DIR="../dockerfiles/$VERSION"
generated=0

for variant in $JDK_VARIANTS; do
    # 上游各版本线的变体集合不同（如 11.0 线无 jdk8），缺失即跳过
    [[ -d "$src/$variant" ]] || continue

    # 上游按 Ubuntu 发行版拆目录（temurin-jammy / temurin-noble / temurin-resolute），
    # 内容仅 FROM 基础镜像不同；优先 noble，上游调整时回退到任一 temurin-* 目录
    vendor_dir=""
    for cand in "$src/$variant/temurin-noble" "$src/$variant"/temurin-*; do
        [[ -f "$cand/Dockerfile" ]] && { vendor_dir="$cand"; break; }
    done
    if [[ -z "$vendor_dir" ]]; then
        echo "ERROR: 上游 $line/$variant 无 temurin-* 成品目录" >&2
        exit 1
    fi

    out_dir="$DOCKERFILES_DIR/$variant"
    mkdir -p "$out_dir"
    cp "$vendor_dir/Dockerfile" "$out_dir/"

    if ! grep -q "^ENV TOMCAT_VERSION $VERSION" "$out_dir/Dockerfile"; then
        echo "ERROR: 上游 $line 线 $variant 变体的 TOMCAT_VERSION 与请求版本 $VERSION 不符" >&2
        exit 1
    fi

    # 基础镜像适配本地 library/eclipse-temurin tag：
    # 上游 eclipse-temurin:{N}-jdk-{suite} → 本地 {major_version} tag（如 eclipse-temurin:21）
    java_version="${variant#jdk}"
    sed -i -E "s|^FROM eclipse-temurin:[0-9]+-jdk-[a-z]+|FROM eclipse-temurin:${java_version}|" "$out_dir/Dockerfile"
    if ! grep -q "^FROM eclipse-temurin:${java_version}$" "$out_dir/Dockerfile"; then
        echo "ERROR: FROM 替换失败: $out_dir/Dockerfile" >&2
        exit 1
    fi

    echo "  $variant → $out_dir/Dockerfile" >&2
    generated=$((generated + 1))
done

if [[ "$generated" -eq 0 ]]; then
    echo "ERROR: 上游 $line 线无任何可构建的 jdk 变体" >&2
    exit 1
fi

echo "✓ tomcat $VERSION: $generated 个变体已生成" >&2

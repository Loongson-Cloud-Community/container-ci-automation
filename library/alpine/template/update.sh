#!/bin/bash
# library/alpine/template/update.sh
# 接收版本号，下载 rootfs
set -eo pipefail

VERSION="$1"

if [[ -z "$VERSION" ]]; then
    echo "Usage: $0 <version>"
    echo "Example: $0 3.24.1"
    exit 1
fi

# 验证版本格式：语义化版本（3.24.1）或日期型版本（20261128，loongarch64 移植树的日期构建）
if [[ ! "$VERSION" =~ ^([0-9]+\.[0-9]+\.[0-9]+|[0-9]{8})$ ]]; then
    echo "ERROR: Invalid version format: $VERSION"
    echo "Expected format: 3.24.1 or 20261128"
    exit 1
fi

LISTING_URL="https://cz.alpinelinux.org/alpine/latest-stable/releases/loongarch64"
FILE_NAME="alpine-minirootfs-${VERSION}-loongarch64.tar.gz"

if [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    # 语义化版本：下载站目录段用 minor 版本（如 v3.24），用 full version / latest-stable 会 404
    ROOTFS_URL="https://cz.alpinelinux.org/alpine/v${VERSION%.*}/releases/loongarch64/${FILE_NAME}"
else
    # 日期型版本：无法由版本号推导 minor 目录段，按 get_versions.sh 抓取的同一列表
    # 解析该文件的实际地址（列表里拿到的文件必然可从列表所在目录下载）
    HREF="$(wget -qO- "$LISTING_URL" | grep -oE "href=\"[^\"]*${FILE_NAME}\"" | head -n1 | sed -E 's/^href="//; s/"$//' || true)"
    case "$HREF" in
        http*) ROOTFS_URL="$HREF" ;;
        /*)    ROOTFS_URL="https://cz.alpinelinux.org${HREF}" ;;
        "")    ROOTFS_URL="${LISTING_URL}/${FILE_NAME}" ;;
        *)     ROOTFS_URL="${LISTING_URL}/${HREF}" ;;
    esac
fi
echo "Downloading rootfs from: $ROOTFS_URL"

mkdir -p out
wget -q -O "out/rootfs.tar.gz" "$ROOTFS_URL"

echo "Rootfs downloaded: out/rootfs.tar.gz"

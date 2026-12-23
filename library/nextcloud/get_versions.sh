#!/bin/bash
# library/nextcloud/get_versions.sh
# 输出上游 nextcloud/docker 各版本线目录 pin 的 Nextcloud 版本号（每行一个，如 35.0.4）
# 上游按 {大版本}/apache/Dockerfile 提交成品目录，版本在 ENV NEXTCLOUD_VERSION 中；
# 版本线目录动态发现（数字目录），新版本线自动纳入
set -eo pipefail

REPO_URL="https://github.com/nextcloud/docker.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 -q "$REPO_URL" "$TMP_DIR/upstream"

for dir in "$TMP_DIR"/upstream/*/; do
    line="$(basename "$dir")"
    [[ "$line" =~ ^[0-9]+$ ]] || continue
    ver="$(sed -n 's/^ENV[[:space:]]\+NEXTCLOUD_VERSION[[:space:]]\+\([0-9.]\+\).*/\1/p' "$dir/apache/Dockerfile" 2>/dev/null)"
    [[ -n "$ver" ]] && echo "$ver"
done | sort -uV

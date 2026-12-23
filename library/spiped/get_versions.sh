#!/bin/bash
# library/spiped/get_versions.sh
# 输出上游 TimWolla/docker-spiped 各版本线目录的 spiped 版本号（每行一个，如 1.6.4）
# 上游为每个版本线维护 {X.Y}/Dockerfile（debian）与 {X.Y}/alpine/Dockerfile，
# 版本号在 Dockerfile 的 ENV SPIPED_VERSION 中
set -eo pipefail

REPO_URL="https://github.com/TimWolla/docker-spiped.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 -q "$REPO_URL" "$TMP_DIR/upstream"

for dir in "$TMP_DIR"/upstream/*/; do
    line="$(basename "$dir")"
    [[ "$line" =~ ^[0-9]+\.[0-9]+$ ]] || continue
    ver="$(sed -n 's/^ENV[[:space:]]\+SPIPED_VERSION=\([0-9.]\+\).*/\1/p' "$dir/Dockerfile")"
    [[ -n "$ver" ]] && echo "$ver"
done | sort -uV

#!/bin/bash
# library/composer/get_versions.sh
# 输出上游 composer/docker 各版本线目录 pin 的 Composer 版本号（每行一个，如 2.2.34）
# 上游为每个版本线维护 {X.Y}/Dockerfile（1.10 / 2.2 / latest 等），
# 版本号在 Dockerfile 的 ENV COMPOSER_VERSION 中；目录名不作为版本轴，全部以 ENV 为准
set -eo pipefail

REPO_URL="https://github.com/composer/docker.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 -q "$REPO_URL" "$TMP_DIR/upstream"

for f in "$TMP_DIR"/upstream/*/Dockerfile; do
    [[ -f "$f" ]] || continue
    ver="$(sed -n 's/^ENV[[:space:]]\+COMPOSER_VERSION=\([0-9.]\+\).*/\1/p' "$f")"
    [[ -n "$ver" ]] && echo "$ver"
done | sort -uV

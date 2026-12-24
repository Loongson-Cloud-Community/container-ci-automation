#!/bin/bash
# langgenius/dify/get_versions.sh
# 输出 Dify 各版本线（X.Y）的最新稳定版本号（每行一个，如 1.21.0）
# 判据取 langgenius/dify 的 git tag（X.Y.Z）
set -eo pipefail
git ls-remote --tags https://github.com/langgenius/dify.git \
    | cut -d'/' -f3- | cut -d'^' -f1 \
    | grep -oE '^[0-9]+\.[0-9]+\.[0-9]+$' \
    | sort -uVr | awk -F. '!seen[$1"."$2]++' | head -3 | sort -uV

#!/bin/bash
# library/nginx/get_versions.sh
# 输出 Nginx 最新稳定版本号（如 1.31.10）
# 判据取 nginx/pkg-oss 的 tag（X.Y.Z-N，上游打包元数据的权威来源）；仅输出最新版
set -eo pipefail
gh api repos/nginx/pkg-oss/tags --jq '.[].name' \
    | grep -E '^[0-9]+\.[0-9]+\.[0-9]+-[0-9]+$' \
    | sed 's/-[0-9]\+$//' | sort -uV | tail -1

#!/bin/bash
# oliver006/redis_exporter/get_versions.sh
# 输出 redis_exporter 版本号（每行一个，如 1.100.0）
# 版本轴取 loongarch64-releases/redis_exporter 的 release（loong64 二进制与版本同源）
set -eo pipefail

gh api repos/loongarch64-releases/redis_exporter/releases --jq '.[].tag_name' \
    | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -uV

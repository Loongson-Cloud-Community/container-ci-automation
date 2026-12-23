#!/bin/bash
# google/cadvisor/get_versions.sh
# 输出 cAdvisor 版本号（每行一个，如 0.61.1）
# 版本轴取 loongarch64-releases/cadvisor 的 release（loong64 二进制与版本同源）
set -eo pipefail

gh api repos/loongarch64-releases/cadvisor/releases --jq '.[].tag_name' \
    | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -uV

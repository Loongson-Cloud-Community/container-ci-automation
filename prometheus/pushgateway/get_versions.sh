#!/bin/bash
# prometheus/pushgateway/get_versions.sh
# 输出 Pushgateway 版本号（每行一个，如 1.9.0）
# 版本轴取 loongarch64-releases/pushgateway 的 release（loong64 二进制与版本同源，
# 避免上游已发版而 loong64 资产未同步的中间态，见 docs/02 2026-11-05 条目同款问题）
set -eo pipefail

gh api repos/loongarch64-releases/pushgateway/releases --jq '.[].tag_name' \
    | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -uV

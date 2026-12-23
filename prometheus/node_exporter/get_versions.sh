#!/bin/bash
# prometheus/node_exporter/get_versions.sh
# 输出 node_exporter 最新稳定版本号（如 1.13.1）
# 版本轴取 loongarch64-releases/node_exporter 的 release（loong64 二进制与版本同源）
set -eo pipefail

gh api repos/loongarch64-releases/node_exporter/releases/latest --jq '.tag_name' \
    | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

#!/bin/bash
# prometheus/prometheus/get_versions.sh
# 输出 Prometheus 最新稳定版本号（如 3.17.0）
# 版本跟随上游 prometheus/prometheus 的 release（loongarch64 二进制由 loongarch64-releases 同步构建）
set -eo pipefail

gh api repos/prometheus/prometheus/releases/latest --jq '.tag_name' \
    | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

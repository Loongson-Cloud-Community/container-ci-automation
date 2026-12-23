#!/bin/bash
# library/kapacitor/get_versions.sh
# 输出 Kapacitor 最新稳定版本号（如 1.8.4）
set -eo pipefail
gh api repos/influxdata/kapacitor/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

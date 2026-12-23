#!/bin/bash
# library/telegraf/get_versions.sh
# 输出 Telegraf 最新稳定版本号（如 1.38.0）
# 判据取 influxdata/telegraf 的 git tag（排除 rc），不走 GitHub API（匿名限流）
set -eo pipefail

git ls-remote --tags https://github.com/influxdata/telegraf.git \
    | cut -d'/' -f3- | cut -d'^' -f1 \
    | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' \
    | sed 's/^v//' | sort -uV | tail -1

#!/bin/bash
# library/influxdb/get_versions.sh
# 输出各主版本线（1.x / 2.x / 3.x）的最新版本号（每行一个）
# 版本来源：influxdata/influxdb 的 git tag（上游无 versions 清单）
set -eo pipefail

# 跳过的版本（旧流水线标记为不可构建，确认可构建前勿删除）
IGNORE_VERSIONS=("2.10.0")

git ls-remote --tags https://github.com/influxdata/influxdb.git \
    | cut -d'/' -f3- \
    | cut -d'^' -f1 \
    | grep -E '^v[1-9][0-9]*\.[0-9]+\.[0-9]+$' \
    | sort -uV \
    | sed 's/^v//' \
    | awk -F. '{ latest[$1] = $0 } END { for (m in latest) print latest[m] }' \
    | sort -V \
    | grep -Fvx -f <(printf '%s\n' "${IGNORE_VERSIONS[@]}") \
    || true

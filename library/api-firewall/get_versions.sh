#!/bin/bash
# library/api-firewall/get_versions.sh
# 输出 api-firewall 各版本线（X.Y）的最新稳定版本号（每行一个，如 0.9.6）
# 判据取 wallarm/api-firewall 的 git tag（vX.Y.Z）
set -eo pipefail
git ls-remote --tags https://github.com/wallarm/api-firewall.git \
    | cut -d'/' -f3- | cut -d'^' -f1 \
    | grep -oE '^v[0-9]+\.[0-9]+\.[0-9]+$' | sed 's/^v//' \
    | sort -uVr | awk -F. '!seen[$1"."$2]++' | head -3 | sort -uV

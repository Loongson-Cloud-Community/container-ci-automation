#!/bin/bash
# library/nats/get_versions.sh
# 输出 nats-server 最新稳定版本号（如 2.15.4）
# 判据取 nats-io/nats-server 的 git tag（排除 rc/beta/dev），不走 GitHub API（匿名限流）
set -eo pipefail

git ls-remote --tags https://github.com/nats-io/nats-server.git \
    | cut -d'/' -f3- | cut -d'^' -f1 \
    | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' \
    | sed 's/^v//' | sort -uV | tail -1

#!/bin/bash
# library/zookeeper/get_versions.sh
# 输出 ZooKeeper 最新稳定版本号（如 3.10.0）
# 上游 apache/zookeeper 只有 git tag（release-X.Y.Z）无 GitHub release，故走 git ls-remote
set -eo pipefail

git ls-remote --tags https://github.com/apache/zookeeper.git \
    | cut -d'/' -f3- | cut -d'^' -f1 \
    | grep -E '^release-[0-9]+\.[0-9]+\.[0-9]+$' \
    | sed 's/^release-//' | sort -uV | tail -1

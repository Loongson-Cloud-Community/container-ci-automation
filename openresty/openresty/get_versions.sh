#!/bin/bash
# openresty/openresty/get_versions.sh
# 输出 OpenResty 最新稳定版本号（如 1.29.2.3，四段版本）
# 判据 = openresty/docker-openresty 的 git tag（X.Y.Z.W[-N]）∩ loongarch64-sources/openresty 有源码资产
# （资产判据同 emqx 先例：官方源码不含 loong64 修复，无重打包资产则不可构建）
set -eo pipefail
gh api repos/loongarch64-sources/openresty/releases --jq '.[].tag_name' \
    | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' \
    | sort -uV | tail -1

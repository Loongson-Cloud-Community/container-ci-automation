#!/bin/bash
# library/haproxy/get_versions.sh
# 输出上游 docker-library/haproxy 各版本线的 HAProxy 版本号（每行一个，如 3.5.1）
# 版本线与版本号以上游 versions.json 为唯一判据（上游 versions.sh 生成并提交）；
# 多版本线并行构建，latest / {major_version} 标签会互相覆盖，故 config.yml 不使用它们
set -eo pipefail

curl -fsSL https://raw.githubusercontent.com/docker-library/haproxy/master/versions.json \
    | jq -r 'to_entries[] | .value.version' \
    | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' \
    | sort -uV

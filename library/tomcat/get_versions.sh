#!/bin/bash
# library/tomcat/get_versions.sh
# 输出上游 docker-library/tomcat 各版本线的 Tomcat 版本号（每行一个，如 9.0.125）
# 版本线与版本号以上游 versions.json 为唯一判据（上游 versions.sh 生成并提交）
set -eo pipefail

curl -fsSL https://raw.githubusercontent.com/docker-library/tomcat/master/versions.json \
    | jq -r 'to_entries[] | .value.version' \
    | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' \
    | sort -uV

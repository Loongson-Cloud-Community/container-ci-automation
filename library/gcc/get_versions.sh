#!/bin/bash
# library/gcc/get_versions.sh
# 输出上游 docker-library/gcc 各版本线的 GCC 版本号（每行一个，如 13.5.0）
# 版本线与版本号以上游 versions.json 为唯一判据（上游 versions.sh 生成并提交）
set -eo pipefail

# 不构建的主版本线（LoongArch64 约束：GCC 12 不支持 LoongArch）
EXCLUDED_MAJORS="12"

curl -fsSL https://raw.githubusercontent.com/docker-library/gcc/master/versions.json \
    | jq -r --arg ex "$EXCLUDED_MAJORS" '
        to_entries[]
        | select(.key as $k | ($ex | split(" ") | index($k)) == null)
        | .value.version
      ' \
    | sort -uV

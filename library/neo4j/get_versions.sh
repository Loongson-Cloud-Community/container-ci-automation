#!/bin/bash
# library/neo4j/get_versions.sh
# 输出 Neo4j 各大版本线的最新稳定版本号（每行一个，如 5.26.35）
# 仅输出有 JDK 映射的大版本（当前 5.x，见 template/update.sh 映射表；4.x 需 jdk11 本地无此线）
set -eo pipefail
git ls-remote --tags https://github.com/neo4j/neo4j.git \
    | cut -d'/' -f3- | cut -d'^' -f1 \
    | grep -oE '^5\.[0-9]+\.[0-9]+$' | sort -uVr \
    | awk -F. '!seen[$1]++' | sort -uV

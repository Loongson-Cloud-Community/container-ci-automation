#!/bin/bash
# apache/flink/get_versions.sh
# 输出 Flink 各版本线（X.Y）的最新稳定版本号（每行一个，如 2.4.0）
# 判据 = apache/flink 的 git tag（release-X.Y.Z）∩ loongarch64-releases/flink 有发行包资产
# （资产判据同 emqx 先例：资产缺位时输出空、CI 保持绿色待恢复，不做空转构建）
set -eo pipefail
gh api repos/loongarch64-releases/flink/releases --jq '.[] | .tag_name + " " + ([.assets[].name] | join(" "))' \
    | sed -nE 's/^release-([0-9]+\.[0-9]+\.[0-9]+).*flink-[0-9.]+-bin-scala_2\.12\.tgz.*/\1/p' \
    | sort -uVr | awk -F. '!seen[$1"."$2]++' | head -3 | sort -uV

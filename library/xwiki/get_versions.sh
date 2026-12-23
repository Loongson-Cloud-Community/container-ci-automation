#!/bin/bash
# library/xwiki/get_versions.sh
# 输出 XWiki 各大版本线的最新稳定版本号（每行一个，如 18.10.1）
# 判据 = xwiki/xwiki-platform 的 git tag（xwiki-platform-X.Y.Z）∩ xwiki-docker 有构建目录的大版本
# （大版本线动态发现：上游 docker 目录决定支持范围，新版本线自动纳入）
set -eo pipefail

# xwiki-docker 提供构建定义的大版本（数字目录，如 16 / 17 / 18 / 18.4）
supported="$(gh api repos/xwiki/xwiki-docker/contents/ --jq '.[].name' | grep -E '^[0-9]+$' | sort -uV)"

git ls-remote --tags https://github.com/xwiki/xwiki-platform.git \
    | cut -d'/' -f3- | cut -d'^' -f1 \
    | grep -oE '^xwiki-platform-[0-9]+\.[0-9]+\.[0-9]+$' \
    | sed 's/^xwiki-platform-//' \
    | sort -uVr \
    | awk -F. -v sup="$supported" '
        BEGIN { n = split(sup, a, "\n"); for (i = 1; i <= n; i++) ok[a[i]] = 1 }
        ($1 in ok) && !seen[$1]++ { print }
      ' | sort -uV

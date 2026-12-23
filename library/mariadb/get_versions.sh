#!/bin/bash
# library/mariadb/get_versions.sh
# 输出 MariaDB 最新稳定版本号（如 11.4.5，上游 tag 形如 mariadb-11.4.5）
set -eo pipefail
gh api repos/MariaDB/server/releases/latest --jq '.tag_name' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1

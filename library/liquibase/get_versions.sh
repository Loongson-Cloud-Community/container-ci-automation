#!/bin/bash
# library/liquibase/get_versions.sh
# 输出 Liquibase 最新稳定版本号（如 5.0.5）
set -eo pipefail
gh api repos/liquibase/liquibase/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

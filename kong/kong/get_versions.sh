#!/bin/bash
# kong/kong/get_versions.sh
# 输出 Kong 最新稳定版本号（如 3.12.0）
set -eo pipefail
gh api repos/Kong/kong/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

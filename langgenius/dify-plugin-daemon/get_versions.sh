#!/bin/bash
# langgenius/dify-plugin-daemon/get_versions.sh
# 输出 dify-plugin-daemon 最新稳定版本号（如 0.6.20）
set -eo pipefail
gh api repos/langgenius/dify-plugin-daemon/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

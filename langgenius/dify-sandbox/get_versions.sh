#!/bin/bash
# langgenius/dify-sandbox/get_versions.sh
# 输出 dify-sandbox 最新稳定版本号（如 0.2.15）
set -eo pipefail
gh api repos/langgenius/dify-sandbox/releases/latest --jq '.tag_name' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1

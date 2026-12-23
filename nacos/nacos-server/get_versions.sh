#!/bin/bash
# nacos/nacos-server/get_versions.sh
# 输出 Nacos 最新稳定版本号（如 2.5.1）
set -eo pipefail
gh api repos/nacos-group/nacos-docker/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

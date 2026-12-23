#!/bin/bash
# helm/helm/get_versions.sh
# 输出 Helm 最新稳定版本号（如 4.3.3）
set -eo pipefail
gh api repos/helm/helm/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

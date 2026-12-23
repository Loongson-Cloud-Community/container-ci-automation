#!/bin/bash
# prometheus-operator/prometheus-operator/get_versions.sh
# 输出 prometheus-operator 最新稳定版本号（如 0.85.0）
set -eo pipefail

gh api repos/prometheus-operator/prometheus-operator/releases/latest --jq '.tag_name' \
    | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

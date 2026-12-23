#!/bin/bash
# fluent/fluentd/get_versions.sh
# 输出 Fluentd 最新稳定版本号（如 1.20.1）
set -eo pipefail
gh api repos/fluent/fluentd/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

#!/bin/bash
# grafana/pyroscope/get_versions.sh
# 输出 Pyroscope 最新稳定版本号（如 1.13.2）
set -eo pipefail
gh api repos/grafana/pyroscope/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

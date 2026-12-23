#!/bin/bash
# library/logstash/get_versions.sh
# 输出 Logstash 最新稳定版本号（如 9.2.1）
set -eo pipefail
gh api repos/elastic/logstash/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

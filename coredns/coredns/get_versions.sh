#!/bin/bash
# coredns/coredns/get_versions.sh
# 输出 CoreDNS 最新稳定版本号（如 1.15.0）
set -eo pipefail
gh api repos/coredns/coredns/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

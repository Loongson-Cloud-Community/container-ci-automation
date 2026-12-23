#!/bin/bash
# emqx/emqx/get_versions.sh
# 输出 EMQX 最新稳定版本号（如 5.9.1）
# 「发现版本」与 update.sh 共用 template/emqx_lib.sh 的发行包命名判据：
# 只报 loong64 资产真实存在的版本（上游已发版而 loong64 产物缺失时不报，避免流水线空转/误报）
set -eo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
source ./template/emqx_lib.sh

version=$(gh api repos/emqx/emqx/releases/latest --jq '.tag_name' | sed 's/^v//' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$')

if wget --quiet --spider "$(emqx_asset_url "$version").sha256" 2>/dev/null; then
    echo "$version"
else
    echo "warn: EMQX $version 无 loong64 资产（$(emqx_asset_url "$version")），跳过" >&2
fi

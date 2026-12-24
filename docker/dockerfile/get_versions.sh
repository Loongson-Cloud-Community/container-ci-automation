#!/bin/bash
# docker/dockerfile/get_versions.sh
# 输出 dockerfile 前端各轨道的版本号（每行一个，如 1.27.0 / 1.27.0-labs）
# 判据取 moby/buildkit 的 git tag（dockerfile/X.Y.Z[-labs]；rc 轨道不迁移，见 AGENTS.md）
set -eo pipefail
git ls-remote --tags https://github.com/moby/buildkit.git \
    | cut -d'/' -f3- | cut -d'^' -f1 \
    | grep -oE '^dockerfile/[0-9]+\.[0-9]+\.[0-9]+(-labs)?$' \
    | sed 's|^dockerfile/||' | sort -uV

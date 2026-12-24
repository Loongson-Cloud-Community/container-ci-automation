#!/bin/bash
# library/znc/get_versions.sh
# 输出 ZNC 最新稳定版本号（如 1.10.0）
# 判据取 znc/znc 的 git tag（znc-X.Y.Z）
set -eo pipefail
git ls-remote --tags https://github.com/znc/znc.git \
    | grep -oE 'refs/tags/znc-[0-9]+\.[0-9]+\.[0-9]+$' \
    | sed 's|refs/tags/znc-||' | sort -uV | tail -1

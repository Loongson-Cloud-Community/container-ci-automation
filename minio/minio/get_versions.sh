#!/bin/bash
# minio/minio/get_versions.sh
# 输出 minio/minio 的 RELEASE.* 版本号（每行一个；历史版本由 processed_versions 去重）
set -eo pipefail
git ls-remote --tags https://github.com/minio/minio.git \
    | cut -d'/' -f3- | cut -d'^' -f1 | grep -E '^RELEASE\.[0-9T:-]+Z$' | sort -uV

#!/bin/bash
# library/phpmyadmin/get_versions.sh
# 输出 phpMyAdmin 最新稳定版本号（如 5.2.3）
# 判据取上游 phpmyadmin/phpmyadmin 的 tag（RELEASE_X_Y_Z → X.Y.Z），排除 rc/beta
set -eo pipefail

git ls-remote --tags https://github.com/phpmyadmin/phpmyadmin.git \
    | cut -d'/' -f3- | cut -d'^' -f1 \
    | grep -E '^RELEASE_[0-9]+_[0-9]+_[0-9]+$' \
    | sed 's/^RELEASE_//; s/_/./g' \
    | sort -uV | tail -1

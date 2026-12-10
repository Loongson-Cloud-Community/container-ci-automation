#!/bin/bash
# library/alpine/get_versions.sh
# 输出最新版本号（1 行）；只认 x.y.z 形式（排除日期型 20261128、rc 后缀 3.25.0_rc1 等）
set -eo pipefail

wget -qO- https://cz.alpinelinux.org/alpine/latest-stable/releases/loongarch64 \
    | grep -oP 'minirootfs-\K\d+\.\d+\.\d+(?=-loongarch64\.tar\.gz)' \
    | sort -V \
    | tail -1

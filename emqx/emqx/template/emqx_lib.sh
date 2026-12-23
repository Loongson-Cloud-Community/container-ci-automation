#!/usr/bin/env bash
# emqx/emqx/template/emqx_lib.sh
# 版本 → 发行包命名的唯一判据（get_versions.sh 与 update.sh 共用，见 docs/02 2026-11-05 条目）
# 5.9 起 EMQX 开源/企业命名分叉（企业版为 emqx-enterprise），与 container-ci 旧流水线判据一致

emqx_pkg_name() {
    local version="$1" name
    local ver_num=$(( 10#${version%%.*} * 1000 + 10#$(echo "$version" | cut -d. -f2) ))
    if [[ "$ver_num" -ge 5009 ]]; then
        name="emqx-enterprise"
    else
        name="emqx"
    fi
    echo "${name}-${version}-debian-loongarch64.tar.gz"
}

emqx_asset_url() {
    local version="$1"
    echo "https://github.com/loongarch64-releases/emqx/releases/download/v${version}/$(emqx_pkg_name "$version")"
}

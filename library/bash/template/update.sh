#!/usr/bin/env bash
# library/bash/template/update.sh
# 接收完整版本号（如 5.2.37）。版本元数据以 GNU FTP 目录为唯一判据（上游元数据驱动，零硬编码）：
#   - 基线 tarball（含 re-roll，如 bash-5.2.37.tar.gz）与其补丁号
#   - 官方补丁上限（bash-X.Y-patches/ 目录）；Dockerfile 构建时自下载补丁，上下文无需补丁文件
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 5.2.37)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

ftpBase='https://ftp.gnu.org/gnu/bash'
alpine_version="3.24"   # 对齐仓库统一版本

line="${VERSION%.*}"
z="${VERSION##*.}"

# FTP tarball 清单 → 该线的基线候选（bash-X.Y.tar.gz 记补丁号 0；bash-X.Y.N.tar.gz 记 N）
base_versions="$(
    wget -qO- "$ftpBase/" \
        | sed -rne '/^(.*[/"[:space:]])?bash-([0-9].+)[.]tar[.]gz([/"[:space:]].*)?$/s//\2/p' \
        | grep -E "^${line//./\\.}(\\.[0-9]+)?$" | sort -V
)"
[[ -n "$base_versions" ]] || { echo "ERROR: FTP 无 $line 线的 tarball" >&2; exit 1; }

# 官方补丁上限
patchmax="$(
    { wget -qO- "$ftpBase/bash-$line-patches/" || :; } \
        | sed -rne "s/.*bash${line//./}-([0-9]{3}).*/\1/p" \
        | sed -e 's/^0*//' | sort -n | tail -1
)"
: "${patchmax:=0}"

# 基线 = 补丁号 <= z 的最高 re-roll
baseline=""; baseline_patch=""
for v in $base_versions; do
    n="${v##*.}"; [[ "$v" == *.*.* ]] || n=0
    if (( n <= z )); then baseline="$v"; baseline_patch="$n"; fi
done
[[ -n "$baseline" ]] || { echo "ERROR: 无补丁号 <= $z 的基线 tarball" >&2; exit 1; }

# 合法性：z 不超过官方补丁上限（或 z 恰为某 re-roll 补丁号）
if (( z > patchmax && z != baseline_patch )); then
    echo "ERROR: 补丁号 $z 超出官方上限 $patchmax（版本不存在）" >&2; exit 1
fi

# 「可构建」判据：基线 tarball 可下载
wget --quiet --spider "$ftpBase/bash-$baseline.tar.gz" \
    || { echo "ERROR: 基线 tarball 不存在: $ftpBase/bash-$baseline.tar.gz" >&2; exit 1; }

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg baseline "$baseline" \
    --arg baseline_patch "$baseline_patch" --arg latest_patch "$z" --arg alpine_version "$alpine_version" \
    '{version: $version, baseline: $baseline, baseline_patch: $baseline_patch,
      latest_patch: $latest_patch, alpine_version: $alpine_version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ bash $VERSION: baseline=$baseline(re-roll $baseline_patch), patches→$z" >&2

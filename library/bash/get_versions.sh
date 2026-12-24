#!/bin/bash
# library/bash/get_versions.sh
# 输出 Bash 各版本线（X.Y）的最新完整版本号（每行一个，如 5.2.37）
# 判据 = GNU FTP 目录（基线 re-roll 与官方补丁上限取最大者）；4.3/5.0 沿 container-ci 忽略清单
set -eo pipefail
ftpBase='https://ftp.gnu.org/gnu/bash'
IGNORE=" 4.3 5.0 "

listing="$(wget -qO- "$ftpBase/")"
lines="$(echo "$listing" \
    | sed -rne '/^(.*[/"[:space:]])?bash-([0-9].+)[.]tar[.]gz([/"[:space:]].*)?$/s//\2/p' \
    | grep -E '^[4-9]+\.[0-9]+(\.[0-9]+)?$' | sort -uV)"

for v in $lines; do
    case "$v" in
        *.*.*) line="${v%.*}"; num="${v##*.}" ;;
        *)     line="$v";      num=0 ;;
    esac
    case "$IGNORE" in *" $line "*) continue ;; esac
    echo "$line $num"
done | sort -uV -k1,1 | while read -r line _; do
    patchmax="$(
        { wget -qO- "$ftpBase/bash-$line-patches/" || :; } \
            | sed -rne "s/.*bash${line//./}-([0-9]{3}).*/\1/p" \
            | sed -e 's/^0*//' | sort -n | tail -1
    )"
    : "${patchmax:=0}"
    rero_max="$(echo "$lines" | grep -E "^${line//./\\.}(\\.[0-9]+)?$" | while read -r v; do
        case "$v" in *.*.*) echo "${v##*.}" ;; *) echo 0 ;; esac; done | sort -n | tail -1)"
    : "${rero_max:=0}"
    full=$(( patchmax > rero_max ? patchmax : rero_max ))
    echo "$line.$full"
done

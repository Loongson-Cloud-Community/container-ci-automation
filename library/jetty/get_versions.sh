#!/bin/bash
# library/jetty/get_versions.sh
# 输出各活跃 Jetty 版本线的最新版本号（每行一个，如 12.1.12 / 9.4.58.v20250814）
# 判据取 Maven Central 的 jetty-server maven-metadata.xml；
# 每条版本线优先取正式版（X.Y.Z 或 *.v*），其次 RC / milestone / beta / alpha
set -eo pipefail

# 跟踪的版本线（按需扩展/裁剪）
MAJOR_LINES="9.4 10 12.0 12.1"

MAVEN_METADATA_URL="https://repo1.maven.org/maven2/org/eclipse/jetty/jetty-server/maven-metadata.xml"

available="$(curl -fsSL "$MAVEN_METADATA_URL" \
    | grep -Eo '<version>[^<]*</version>' | awk -F'[<>]' '{print $3}' | sort -Vr)"

for line in $MAJOR_LINES; do
    full=() rc=() milestone=() beta=() alpha=()
    while read -r candidate; do
        [[ "$candidate" == "$line".* ]] || continue
        if [[ "$candidate" == *.M* ]]; then
            milestone+=("$candidate")
        elif [[ "$candidate" == *.RC* ]]; then
            rc+=("$candidate")
        elif [[ "$candidate" == *.v* || "$candidate" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
            full+=("$candidate")
        elif [[ "$candidate" == *alpha* ]]; then
            alpha+=("$candidate")
        elif [[ "$candidate" == *beta* ]]; then
            beta+=("$candidate")
        fi
    done <<< "$available"

    for list in full rc milestone beta alpha; do
        eval "chosen=(\"\${${list}[@]}\")"
        if [[ "${#chosen[@]}" -gt 0 ]]; then
            echo "${chosen[0]}"
            break
        fi
    done
done

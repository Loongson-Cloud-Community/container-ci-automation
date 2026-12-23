#!/usr/bin/env bash
# library/jetty/template/update.sh
# 接收完整版本号（如 12.1.12），校验 Maven Central 该版本的 jetty-home 发行包可用，
# 生成 versions.json（Dockerfile 渲染所需的版本元数据）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 12.1.12)}"

# 发行包 URL（与模板中 ENV JETTY_TGZ_URL 同源；这里做「可构建」判据：
# 发现版本（get_versions.sh 读 metadata）与获取元数据必须同判据，
# 防止 metadata 已列而资产未上传的中间状态，见 docs/02 2026-11-05 条目）
JETTY_TGZ_URL="https://repo1.maven.org/maven2/org/eclipse/jetty/jetty-home/${VERSION}/jetty-home-${VERSION}.tar.gz"

if ! wget --quiet --spider "$JETTY_TGZ_URL"; then
    echo "ERROR: jetty-home 发行包不存在或不可下载: $JETTY_TGZ_URL" >&2
    exit 1
fi

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"

new_data=$(jq -n --arg version "$VERSION" '{version: $version}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ jetty $VERSION: 发行包可用" >&2

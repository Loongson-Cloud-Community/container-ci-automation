#!/usr/bin/env bash
# library/influxdb/template/update.sh
# 接收版本号，下载上游上下文文件（entrypoint 等）并提取模板元数据，生成 versions.json
# 上游上下文目录随版本线变化：v1/v2 为 influxdb/{minor}/alpine，v3 为 influxdb/{minor}-core
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="$1"

if [[ -z "$VERSION" ]]; then
    echo "Usage: $0 <version>"
    echo "Example: $0 2.10.3"
    exit 1
fi

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid version format: $VERSION. Expected format: X.Y.Z"
    exit 1
fi

MAJOR="${VERSION%%.*}"
MINOR="${VERSION%.*}"

# 基础镜像版本（集中管理）
alpine_version="3.24"    # 对齐仓库统一版本（上游 1.x/2.x 为 alpine:3.23）
debian_version="forky"   # Debian 统一 forky（上游 v3 为 ubuntu:24.04，无 loong64）

# 上游仓库（构建上下文的 entrypoint 等辅助文件来源）
UPSTREAM_REPO="influxdata/influxdata-docker"
UPSTREAM_BASE="https://raw.githubusercontent.com/${UPSTREAM_REPO}/master"

# 按主版本线确定上游上下文目录与辅助文件清单
case "$MAJOR" in
    1)
        upstream_dir="influxdb/${MINOR}/alpine"
        aux_files=(entrypoint.sh influxdb.conf init-influxdb.sh)
        ;;
    2)
        upstream_dir="influxdb/${MINOR}/alpine"
        aux_files=(entrypoint.sh default-config.yml)
        ;;
    3)
        upstream_dir="influxdb/${MINOR}-core"
        aux_files=(entrypoint.sh)
        ;;
    *)
        echo "ERROR: 不支持的主版本号: $MAJOR"
        exit 1
        ;;
esac

# === 下载上游上下文文件（apply-templates.sh 复制进构建目录）===
mkdir -p "out/${VERSION}"
for f in "${aux_files[@]}"; do
    echo "Downloading ${upstream_dir}/${f} ..." >&2
    if ! curl -fsSL --retry 3 -o "out/${VERSION}/${f}" "${UPSTREAM_BASE}/${upstream_dir}/${f}"; then
        echo "ERROR: 下载失败: ${UPSTREAM_BASE}/${upstream_dir}/${f}（上游缺该版本线目录？）"
        exit 1
    fi
done

# === 提取模板元数据 ===
# v2 的 dasel / influx-cli 版本随版本线变化，从上游该线 Dockerfile 提取
dasel_version=""
influx_cli_version=""
if [[ "$MAJOR" == "2" ]]; then
    upstream_dockerfile=$(curl -fsSL --retry 3 "${UPSTREAM_BASE}/${upstream_dir}/Dockerfile")
    dasel_version=$(sed -n 's#.*TomWright/dasel/releases/download/\(v[^/]*\)/.*#\1#p' <<<"$upstream_dockerfile" | head -n 1)
    influx_cli_version=$(sed -n 's/^[[:space:]]*ENV[[:space:]]\+INFLUX_CLI_VERSION[[:space:]=]\+\([^[:space:]]\+\).*/\1/p' <<<"$upstream_dockerfile" | head -n 1)
    if [[ -z "$dasel_version" || -z "$influx_cli_version" ]]; then
        echo "ERROR: 从 ${upstream_dir}/Dockerfile 提取 dasel/influx-cli 版本失败（上游写法变化？）"
        exit 1
    fi
    echo "DASEL_VERSION: $dasel_version" >&2
    echo "INFLUX_CLI_VERSION: $influx_cli_version" >&2
fi

# === 构建版本数据 ===
if [[ -f versions.json ]] && [[ -s versions.json ]]; then
    json=$(< versions.json)
else
    json='{}'
fi

new_data=$(
    jq -n \
        --arg version "$VERSION" \
        --arg dasel_version "$dasel_version" \
        --arg influx_cli_version "$influx_cli_version" \
        --arg alpine_version "$alpine_version" \
        --arg debian_version "$debian_version" \
        '{
            version: $version,
            dasel_version: $dasel_version,
            influx_cli_version: $influx_cli_version,
            alpine_version: $alpine_version,
            debian_version: $debian_version
        }'
)

json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "Version info saved to versions.json" >&2

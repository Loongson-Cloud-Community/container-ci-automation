#!/usr/bin/env bash
# apache/flink/template/update.sh
# 接收完整版本号（如 2.4.0）。组装构建上下文并生成 versions.json：
#   - docker-entrypoint.sh 取上游 apache/flink-docker 对应版本线目录（1:1）
#   - flink 发行包走 loongarch64-releases（上游官方无 loong64 构建）
#   - 版本条件块（<2.2 装 gosu / >=2.2 USER flink）由本脚本生成，经 {AFTER_TGZ_BLOCK}/{BEFORE_ENTRYPOINT_BLOCK} 注入
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 2.4.0)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

major="${VERSION%%.*}"; minor="${VERSION#*.}"; minor="${minor%%.*}"
ver_num=$(( 10#$major * 1000 + 10#$minor ))

# 「可构建」判据：loong64 发行包存在
tgz_url="https://github.com/loongarch64-releases/flink/releases/download/release-${VERSION}/flink-${VERSION}-bin-scala_2.12.tgz"
wget --quiet --spider "$tgz_url" || { echo "ERROR: loong64 发行包不存在: $tgz_url" >&2; exit 1; }

# 辅助文件取上游 flink-docker 版本线目录
out_dir="../dockerfiles/$VERSION/debian"
rm -rf "$out_dir"; mkdir -p "$out_dir"
curl -fsSL -o "$out_dir/docker-entrypoint.sh" \
    "https://raw.githubusercontent.com/apache/flink-docker/master/${major}.${minor}/scala_2.12-java17-ubuntu/docker-entrypoint.sh" \
    || { echo "ERROR: 上游 docker-entrypoint.sh 获取失败（版本线目录变化？）" >&2; exit 1; }
chmod +x "$out_dir/docker-entrypoint.sh"

# 版本条件块（container-ci dockerfile-maker 同款语义，固化为版本化生成）
after_tgz_block=""; before_entrypoint_block=""
if (( ver_num < 2002 )); then
    after_tgz_block="$(cat <<'BLK'
ENV GOSU_VERSION=1.19
RUN set -ex; \
  wget -nv -O /usr/local/bin/gosu "https://github.com/loongarch64-releases/gosu/releases/download/${GOSU_VERSION}/gosu-loong64"; \
  chmod +x /usr/local/bin/gosu; \
  gosu nobody true
BLK
)"
else
    before_entrypoint_block="USER flink"
fi

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" \
    --arg after_tgz_block "$after_tgz_block" --arg before_entrypoint_block "$before_entrypoint_block" \
    '{version: $version, after_tgz_block: $after_tgz_block, before_entrypoint_block: $before_entrypoint_block}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json
echo "✓ flink $VERSION: 条件块已生成（ver_num=$ver_num）" >&2

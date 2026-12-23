#!/usr/bin/env bash
# library/xwiki/template/update.sh
# 接收完整版本号（如 18.10.1），组装构建上下文并生成 versions.json：
#   - 上游 xwiki-docker {大版本}/{db}-tomcat/ 目录的辅助文件（setenv.sh、hibernate.cfg.xml 等）
#   - xwiki war 校验和（本地下载计算；container-ci 旧流水线删除了校验，本地恢复）
#   - 本地 tomcat 变体 tag（上游 FROM tomcat:{major}-jre{N} → 本地 {line}-jdk{N}，见 AGENTS.md）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 18.10.1)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

major="${VERSION%%.*}"

TMP_DIR="$(mktemp -d)"; trap 'rm -rf "$TMP_DIR"' EXIT
git clone --depth 1 -q https://github.com/xwiki/xwiki-docker.git "$TMP_DIR/upstream"

war_url="https://maven.xwiki.org/releases/org/xwiki/platform/xwiki-platform-distribution-war/${VERSION}/xwiki-platform-distribution-war-${VERSION}.war"
TMP_WAR="$(mktemp)"; trap 'rm -rf "$TMP_DIR"; rm -f "$TMP_WAR"' EXIT
wget -q -O "$TMP_WAR" "$war_url" || { echo "ERROR: xwiki war 下载失败: $war_url" >&2; exit 1; }
sha256="$(sha256sum "$TMP_WAR" | cut -d' ' -f1)"

DOCKERFILES_DIR="../dockerfiles/$VERSION"
tomcat_tag=""
for db in mariadb mysql postgres; do
    src="$TMP_DIR/upstream/$major/$db-tomcat"
    [[ -d "$src" ]] || { echo "ERROR: 上游无目录 $major/$db-tomcat" >&2; exit 1; }

    # 本地 tomcat 变体 tag：按上游 FROM tomcat:{major}-jre{N} 映射（jre* 本地以 jdk* 承接）
    if [[ -z "$tomcat_tag" ]]; then
        read -r tm_line tm_java <<<"$(sed -n 's/^FROM tomcat:\([0-9]\+\)\(-jre\([0-9]\+\)\)\?.*/\1 \3/p' "$src/Dockerfile" | head -1)"
        case "$tm_line" in
            9) tm_line="9.0" ;; 10) tm_line="10.1" ;; 11) tm_line="11.0" ;;
        esac
        tomcat_tag="${tm_line}-jdk${tm_java}"
    fi

    out_dir="$DOCKERFILES_DIR/$db"
    rm -rf "$out_dir"; mkdir -p "$out_dir"
    cp -r "$src/." "$out_dir/"
    rm -f "$out_dir/Dockerfile"
    echo "  $db 辅助文件 → $out_dir" >&2
done

json='{}'
[[ -f versions.json ]] && json="$(< versions.json)"
new_data=$(jq -n --arg version "$VERSION" --arg sha256 "$sha256" --arg tomcat_tag "$tomcat_tag" \
    '{version: $version, sha256: $sha256, tomcat_tag: $tomcat_tag}')
json=$(echo "$json" | jq -c --argjson d "$new_data" '.[$d.version] = $d')
echo "$json" | jq -S . > versions.json

echo "✓ xwiki $VERSION: sha256=$sha256, tomcat=$tomcat_tag" >&2

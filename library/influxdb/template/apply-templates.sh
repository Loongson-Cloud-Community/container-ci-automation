#!/usr/bin/env bash
# library/influxdb/template/apply-templates.sh
# 接收版本号，读取 versions.json，按主版本线渲染对应模板生成 Dockerfile，
# 并复制 update.sh 下载的上游上下文文件（entrypoint 等）到构建目录
set -Eeuo pipefail

VERSION="$1"

if [[ -z "$VERSION" ]]; then
    echo "Usage: $0 <version>"
    echo "Example: $0 2.10.3"
    exit 1
fi
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$BASH_SOURCE")")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DOCKERFILES_DIR="$PROJECT_DIR/dockerfiles"

if [[ ! -f "$SCRIPT_DIR/versions.json" ]]; then
    echo "ERROR: versions.json not found. Run update.sh first."
    exit 1
fi

MAJOR="${VERSION%%.*}"
MINOR_LINE="${VERSION#*.}"
MINOR_LINE="${MINOR_LINE%.*}"

# 按主版本线选变体与模板（变体名与 config.yml 的 variants[].name 逐字一致）
case "$MAJOR" in
    1) VARIANT="v1"; TEMPLATE="Dockerfile-v1.template" ;;
    2) VARIANT="v2"; TEMPLATE="Dockerfile-v2.template" ;;
    3) VARIANT="v3"; TEMPLATE="Dockerfile-v3.template" ;;
    *)
        echo "ERROR: 不支持的主版本号: $MAJOR"
        exit 1
        ;;
esac

# 从 versions.json 提取变量
V_VERSION=$(jq -r --arg v "$VERSION" '.[$v].version // empty' "$SCRIPT_DIR/versions.json")
V_DASEL=$(jq -r --arg v "$VERSION" '.[$v].dasel_version // empty' "$SCRIPT_DIR/versions.json")
V_INFLUX_CLI=$(jq -r --arg v "$VERSION" '.[$v].influx_cli_version // empty' "$SCRIPT_DIR/versions.json")
V_ALPINE=$(jq -r --arg v "$VERSION" '.[$v].alpine_version // empty' "$SCRIPT_DIR/versions.json")
V_DEBIAN=$(jq -r --arg v "$VERSION" '.[$v].debian_version // empty' "$SCRIPT_DIR/versions.json")

if [[ -z "$V_VERSION" ]]; then
    echo "ERROR: Version $VERSION not found in versions.json"
    exit 1
fi

echo "Generating Dockerfiles for influxdb $V_VERSION (variant $VARIANT)"

OUT_DIR="$DOCKERFILES_DIR/$VERSION/$VARIANT"
mkdir -p "$OUT_DIR"

sed \
    -e "s/{VERSION}/$V_VERSION/g" \
    -e "s/{ALPINE_VERSION}/$V_ALPINE/g" \
    -e "s/{DEBIAN_VERSION}/$V_DEBIAN/g" \
    -e "s/{DASEL_VER}/$V_DASEL/g" \
    -e "s/{INFLUX_CLI_VER}/$V_INFLUX_CLI/g" \
    "$SCRIPT_DIR/$TEMPLATE" > "$OUT_DIR/Dockerfile"

# 上游 2.x 版本线 <= 2.8 使用 su-exec（setpriv 是 2.9+ 新线写法）
if [[ "$MAJOR" == "2" ]] && (( MINOR_LINE <= 8 )); then
    sed -i 's/setpriv/su-exec/' "$OUT_DIR/Dockerfile"
fi

# 复制上游上下文文件（entrypoint.sh 等）到构建目录（update.sh 下载到 template/out/）
if [[ -d "$SCRIPT_DIR/out/$VERSION" ]]; then
    cp "$SCRIPT_DIR/out/$VERSION/"* "$OUT_DIR/"
    chmod +x "$OUT_DIR"/*.sh 2>/dev/null || true
fi

echo "  生成: dockerfiles/$VERSION/$VARIANT/Dockerfile"
echo "Done."

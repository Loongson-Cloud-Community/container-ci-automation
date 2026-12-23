#!/usr/bin/env bash
# library/composer/template/update.sh
# 接收完整版本号（如 2.2.34），下载上游 pin 该版本的成品 Dockerfile 与辅助文件，
# 输出到 ../dockerfiles/{version}/{variant}/
# （erlang 模式：上游提交成品 Dockerfile 且已 pin 基础镜像 php:{X}-alpine，无需改写）
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 2.2.34)}"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid version format: $VERSION (expected X.Y.Z)" >&2
    exit 1
fi

REPO_URL="https://github.com/composer/docker.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 -q "$REPO_URL" "$TMP_DIR/upstream"

# 定位 pin 该版本的版本线目录（上游目录名可能是 1.10 / 2.2 / latest，不作为版本轴）
src=""
for dir in "$TMP_DIR"/upstream/*/; do
    if [[ -f "$dir/Dockerfile" ]] && grep -q "^ENV COMPOSER_VERSION=$VERSION\$" "$dir/Dockerfile"; then
        src="$dir"
        break
    fi
done

if [[ -z "$src" ]]; then
    echo "ERROR: 上游无 pin Composer $VERSION 的 Dockerfile" >&2
    exit 1
fi

out_dir="../dockerfiles/$VERSION/alpine"
mkdir -p "$out_dir"
cp "$src/Dockerfile" "$src/docker-entrypoint.sh" "$out_dir/"

# 基础镜像保持上游原样（php:{X}-alpine，不加 registry 前缀，约束 2）；
# 仅校验 FROM 形态，上游结构变化时显式报错
if ! grep -qE '^FROM php:[0-9.]+-alpine' "$out_dir/Dockerfile"; then
    echo "ERROR: 上游 Dockerfile FROM 形态变化: $out_dir/Dockerfile" >&2
    exit 1
fi

echo "✓ composer $VERSION ← $(basename "${src%/}")/Dockerfile" >&2

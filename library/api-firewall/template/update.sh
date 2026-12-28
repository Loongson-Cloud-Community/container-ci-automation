#!/usr/bin/env bash
# library/api-firewall/template/update.sh
# 接收完整版本号（如 0.9.6），提取上游 wallarm/api-firewall 成品 Dockerfile 构建上下文并做 loong64 适配
# （erlang 直下模式）。版本值不硬编码：基础镜像取上游声明值 + 仓库统一 alpine 版本，
# builder 的 golang 版本按上游声明的版本线在本仓库 library/golang 的已构建版本中解析
set -Eeuo pipefail
cd "$(dirname "$(readlink -f "$BASH_SOURCE")")"

VERSION="${1:?Usage: $0 <version>  (e.g. $0 0.9.6)}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ERROR: Invalid version: $VERSION" >&2; exit 1; }

alpine_version="3.24"   # 对齐仓库统一版本
namespace="github.com/wallarm/api-firewall"

out_dir="../dockerfiles/$VERSION/debian"
rm -rf "$out_dir"; mkdir -p "$out_dir"

TMP_DIR="$(mktemp -d)"; trap 'rm -rf "$TMP_DIR"' EXIT
git clone -q --depth 1 --branch "v$VERSION" https://github.com/wallarm/api-firewall.git "$TMP_DIR/up" \
    || { echo "ERROR: 上游无 tag v$VERSION（或资产下架）" >&2; exit 1; }
cp -r "$TMP_DIR/up/." "$out_dir/"
[[ -f "$out_dir/Dockerfile" ]] || { echo "ERROR: 上游缺 Dockerfile" >&2; exit 1; }

# builder golang 基座：上游声明的版本线（如 1.25）→ 本仓库 library/golang 已构建的最新同线版本
# （grep 无匹配在 set -e/pipefail 下会使命令替换赋值整体失败并静默退出，故加 || true 后显式判断）
golang_line="$(sed -n -E 's/^FROM golang:([0-9]+\.[0-9]+).*/\1/p' "$out_dir/Dockerfile" | head -1)"
[[ -n "$golang_line" ]] || { echo "ERROR: 无法从上游 Dockerfile 解析 golang 版本线" >&2; exit 1; }
built_versions="../../golang/processed_versions.txt"
golang_ver="$(grep -E "^${golang_line//./\\.}\.[0-9]+$" "$built_versions" | sort -uV | tail -1 || true)"
if [[ -z "$golang_ver" ]]; then
    # 缺同线版本（如 v0.7.4 声明 1.21，而 library/golang 最早构建 1.23）：
    # 回退到数值上与声明线最近的已构建线（Go 工具链向后兼容，可构建 go 1.21 源码），不跳过任何上游版本
    fallback_line="$(grep -oE '^[0-9]+\.[0-9]+' "$built_versions" | sort -uV \
        | awk -F. -v M="${golang_line%%.*}" -v m="${golang_line#*.}" \
            'BEGIN { bd = -1 }
             { d = ($1 - M) * 1000 + ($2 - m); if (d < 0) d = -d;
               if (bd < 0 || d < bd) { bd = d; best = $0 } }
             END { print best }' || true)"
    [[ -n "$fallback_line" ]] || { echo "ERROR: library/golang 已构建版本中无任何 golang 版本（见 AGENTS.md 交叉引用）" >&2; exit 1; }
    golang_ver="$(grep -E "^${fallback_line//./\\.}\.[0-9]+$" "$built_versions" | sort -uV | tail -1 || true)"
    [[ -n "$golang_ver" ]] || { echo "ERROR: library/golang $fallback_line 线无完整版本号（见 AGENTS.md 交叉引用）" >&2; exit 1; }
    echo "WARN: library/golang 已构建版本中无 $golang_line 线，回退到最近可用线 $fallback_line（golang:$golang_ver-alpine）" >&2
fi

# loong64 适配（container-ci dockerfile-maker 补丁固化为通用形态）
sed -i -E \
    -e "s|^FROM golang:[0-9.]+(-alpine[0-9.]*)? AS|FROM golang:$golang_ver-alpine AS|" \
    -e "s|alpine:[0-9.]+|alpine:$alpine_version|g" \
    -e "s|^ARG APIFIREWALL_NAMESPACE.*|ARG APIFIREWALL_NAMESPACE=$namespace|" \
    -e "s|^ARG APIFIREWALL_VERSION.*|ARG APIFIREWALL_VERSION=$VERSION|" \
    "$out_dir/Dockerfile"
grep -q "FROM golang:$golang_ver-alpine" "$out_dir/Dockerfile" || { echo "ERROR: golang 基座适配失败" >&2; exit 1; }
grep -q "ARG APIFIREWALL_VERSION=$VERSION" "$out_dir/Dockerfile" || { echo "ERROR: 版本参数注入失败" >&2; exit 1; }

echo "✓ api-firewall $VERSION: golang=$golang_ver-alpine, alpine=$alpine_version" >&2

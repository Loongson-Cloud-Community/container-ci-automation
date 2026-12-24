#!/usr/bin/env bash
# library/api-firewall/template/apply-templates.sh
# 空操作：本项目为 erlang 直下模式，update.sh 已产出最终构建上下文（与 library/erlang 一致）
set -Eeuo pipefail
echo "✓ api-firewall ${1:?Usage: $0 <version>}: 直下模式，无模板渲染" >&2

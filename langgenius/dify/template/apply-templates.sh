#!/usr/bin/env bash
# langgenius/dify/template/apply-templates.sh
# 空操作：补丁集在 update.sh 已产出最终构建上下文（web Dockerfile 为上游成品 + 补丁，api 为项目模板）
set -Eeuo pipefail
echo "✓ dify ${1:?Usage: $0 <version>}: 直下模式，无模板渲染" >&2

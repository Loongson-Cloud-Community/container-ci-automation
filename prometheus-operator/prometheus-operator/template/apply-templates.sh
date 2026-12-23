#!/usr/bin/env bash
# prometheus-operator/prometheus-operator/template/apply-templates.sh
# 空操作：构建上下文与 Dockerfile 由 update.sh 直接生成，无需模板渲染
set -Eeuo pipefail

echo "✓ apply-templates.sh: 无需操作（已由 update.sh 生成）" >&2

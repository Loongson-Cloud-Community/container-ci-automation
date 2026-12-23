#!/bin/bash
# library/wordpress/get_versions.sh
# 输出上游 docker-library/wordpress 的 WordPress 版本号（如 7.2.0）
# 以上游 versions.json 的 latest 系列为唯一判据（上游 versions.sh 生成并提交）；
# beta / cli 系列不迁移（cli 为 wp-cli 版本轴，见 AGENTS.md 已知问题）
set -eo pipefail

curl -fsSL https://raw.githubusercontent.com/docker-library/wordpress/master/versions.json \
    | jq -r '.latest.version' \
    | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$'

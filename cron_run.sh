#!/bin/bash
# 每日签到定时任务包装脚本：随机延迟 0-30 分钟后执行签到，成功则写日期标记
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MARK="$SCRIPT_DIR/.last_sign_date"
unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY
cd "$SCRIPT_DIR" || exit 1
sleep $((RANDOM % 1800))
TMP=$(mktemp)
docker compose run --rm miui-sign > "$TMP" 2>&1
cat "$TMP" >> "$SCRIPT_DIR/cron.log"
if grep -qE "每日签到任务已完成|每日签到结果: 成长值" "$TMP"; then
  date +%F > "$MARK"
fi
rm -f "$TMP"

#!/bin/bash
# 开机补签：若当天定时任务已错过且尚未签到，则补签一次
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LOG="$SCRIPT_DIR/cron.log"
MARK="$SCRIPT_DIR/.last_sign_date"
TODAY=$(date +%F)

# 等待 Docker 就绪（开机时可能尚未启动，最多等 5 分钟）
for _ in $(seq 1 30); do
  docker info >/dev/null 2>&1 && break
  sleep 10
done
if ! docker info >/dev/null 2>&1; then
  echo "$(date "+%F %T") 开机补签：Docker 未就绪，跳过" >> "$LOG"
  exit 1
fi

# 今天已签到则跳过
if [ -f "$MARK" ] && [ "$(cat "$MARK")" = "$TODAY" ]; then
  exit 0
fi

# 未到定时任务触发时间（05:05）则不补签
now=$(date +%H%M)
[ "$((10#$now))" -lt 506 ] && exit 0

# 执行补签
unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY
cd "$SCRIPT_DIR" || exit 1
echo "$(date "+%F %T") 开机补签开始" >> "$LOG"
TMP=$(mktemp)
docker compose run --rm miui-sign > "$TMP" 2>&1
cat "$TMP" >> "$LOG"
if grep -qE "每日签到任务已完成|每日签到结果: 成长值" "$TMP"; then
  date +%F > "$MARK"
  echo "$(date "+%F %T") 开机补签成功" >> "$LOG"
else
  echo "$(date "+%F %T") 开机补签未确认成功，详见上方日志" >> "$LOG"
fi
rm -f "$TMP"

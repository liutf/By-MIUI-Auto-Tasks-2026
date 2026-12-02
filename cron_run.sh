#!/bin/bash
# 每日签到定时任务包装脚本：随机延迟 0-30 分钟后执行签到
unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY
cd /vol1/1000/docker/miui-sign/app || exit 1
sleep $((RANDOM % 1800))
docker compose run --rm miui-sign >> /vol1/1000/docker/miui-sign/app/cron.log 2>&1

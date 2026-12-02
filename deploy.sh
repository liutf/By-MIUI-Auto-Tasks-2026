#!/bin/bash
# 飞牛 OS 一键部署脚本 — 小米社区自动签到（By-MIUI 版）
# 用法：在 NAS 上把整个 deploy 目录上传后，cd 到该目录执行：bash deploy.sh
# 前提：飞牛 OS 已开启 SSH、已安装 Docker 应用

set -e

DEPLOY_DIR="${1:-$(cd "$(dirname "$0")" && pwd)}"
echo "部署目录: $DEPLOY_DIR"
cd "$DEPLOY_DIR"

# 1. 检查 docker
if ! command -v docker >/dev/null 2>&1; then
    echo "错误：未找到 docker，请先在飞牛应用中心安装 Docker"
    exit 1
fi

# 2. 检查配置
if [ ! -f data/config.yaml ]; then
    echo "未找到 data/config.yaml，从模板创建..."
    cp data/config.yaml.example data/config.yaml
    echo "请编辑 data/config.yaml 填入：uid、password、2Captcha api_key"
    echo "cookie 可通过首次扫码登录自动写入（见部署文档第五章）"
    exit 1
fi

# 3. 关闭代理（小米国内接口走代理会触发风控）
unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY

# 4. 构建镜像
echo "构建镜像..."
docker compose build

# 5. 试运行一次，验证签到
echo "试运行一次..."
docker compose run --rm miui-sign

# 6. 配置 crontab（每天 5 点，随机延迟 0-30 分钟）
echo "配置定时任务..."
CRON_LINE="5 5 * * * cd $DEPLOY_DIR && sleep \$((RANDOM % 1800)) && docker compose run --rm miui-sign >> $DEPLOY_DIR/cron.log 2>&1"
(crontab -l 2>/dev/null | grep -v "miui-sign" ; echo "$CRON_LINE") | crontab -

echo "===== 部署完成 ====="
echo "定时任务：每天 05:05（随机延迟 0-30 分钟）"
crontab -l | grep miui-sign
echo "查看日志：tail -f $DEPLOY_DIR/cron.log"

# MIUI Auto Tasks

小米社区自动签到及每日任务脚本，支持多账号、人机验证自动解决、多渠道消息推送。

## 功能

- 每日签到（社区成长值）
- 浏览帖子超过10秒
- 浏览个人主页10秒
- 浏览指定专题页
- 浏览视频帖子超过5分钟
- 点赞他人帖子
- 加入/退出小米圈子
- 参与拔萝卜获得奖励
- 微信小程序签到获额外成长值

## 环境要求

- Python 3.10+

## 安装

```bash
pip install -r requirements.txt
```

## 配置

编辑 `data/config.yaml` 文件：

```yaml
preference:
    geetest_url: ''
    geetest_params: {}
    geetest_data: {}
    api_key: ''  # 2Captcha API Key（用于自动过人机验证）

accounts:
-   uid: '你的UID'
    password: '密码或MD5'
    cookies:
        passToken: ''
        miui_vip_a_serviceToken: ''
        miui_vip_a_slh: ''
        miui_vip_a_ph: ''
        cUserId: ''
    login_user_agent: 'Mozilla/5.0 ...' #不建议修改UA
    user_agent: 'Mozilla/5.0 ...' #不建议修改UA
    device: ''
    device_model: ''
    CheckIn: true        # 每日签到
    BrowseUserPage: true # 浏览个人主页
    BrowsePost: true     # 浏览帖子
    BrowseVideoPost: true # 浏览视频
    ThumbUp: true        # 点赞帖子
    BrowseSpecialPage: true # 浏览专题页
    BoardFollow: true    # 加入圈子
    CarrotPull: true     # 拔萝卜
    WxSign: true         # 微信签到

ONEPUSH:
    notifier: ''  # 推送方式
    params:
        title: 小米社区签到
        markdown: false
        token: ''
        userid: ''
```

### 任务开关说明

在每个账号下，将对应任务设为 `true` 启用，`false` 禁用。

### 人机验证

脚本在签到时可能触发极验人机验证，需要配置 [2Captcha](https://2captcha.com/) 的 API Key 来自动解决。在 `preference.api_key` 中填入你的 key。

## 消息推送

支持以下推送渠道（在 `notify.py` 中通过环境变量或直接修改 `push_config` 配置）：

| 渠道 | 配置项 |
|------|--------|
| Bark | `BARK_PUSH` |
| 钉钉机器人 | `DD_BOT_TOKEN` + `DD_BOT_SECRET` |
| 飞书机器人 | `FSKEY` |
| Telegram | `TG_BOT_TOKEN` + `TG_USER_ID` |
| 企业微信应用 | `QYWX_AM` |
| 企业微信机器人 | `QYWX_KEY` |
| Server酱 | `PUSH_KEY` |
| Push+ | `PUSH_PLUS_TOKEN` |
| go-cqhttp | `GOBOT_URL` + `GOBOT_QQ` |
| Gotify | `GOTIFY_URL` + `GOTIFY_TOKEN` |
| PushDeer | `DEER_KEY` |
| PushMe | `PUSHME_KEY` |
| SMTP邮件 | `SMTP_SERVER` + `SMTP_EMAIL` + `SMTP_PASSWORD` |
| Ntfy | `NTFY_URL` + `NTFY_TOPIC` |
| 自定义Webhook | `WEBHOOK_URL` + `WEBHOOK_METHOD` |

## 运行

```bash
python miuitask.py
```

## 注意事项

- 启用功能意味着你愿意自行承担相关风险
- 建议使用代理时确保代理稳定，否则 2Captcha 请求可能失败
- 如不需要代理，运行前清除代理环境变量：
  ```bash
  # Windows PowerShell
  $env:HTTP_PROXY = ""
  $env:HTTPS_PROXY = ""
  ```

## 飞牛 OS 部署补充

### 基础镜像拉取失败（Docker Hub 不通 / fnOS 镜像源 401）

部分网络环境下 Docker Hub 直连超时，飞牛自带的 `https://docker.fnnas.com` 镜像源返回 401。可用第三方镜像源手动拉取并打本地标签，`Dockerfile` 无需改动：

```bash
docker pull docker.1ms.run/library/python:3.13-slim
docker tag docker.1ms.run/library/python:3.13-slim python:3.13-slim
docker compose build
```

### 首次扫码登录

仓库自带的 `qr_wait.py` 依赖 `/tmp/qr_login_url.txt`，但仓库内没有生成该文件的脚本。请使用 `qr_login_full.py` 完成扫码登录：

```bash
docker compose run --rm miui-sign python qr_login_full.py
```

脚本会打印字符二维码并保存 `data/qr_login.png`，扫码确认后自动把 cookie 写入 `data/config.yaml`。

### 定时任务的注意事项

`deploy.sh` 会把随机延迟逻辑写入 `cron_run.sh`，再由 crontab 调用。原因是 crontab 里的 `%` 会被当作命令输入结束符，且 `/bin/sh` 没有 `$RANDOM`，直接写在 crontab 里会导致任务无法执行。

## 致谢

基于 [miui-auto-tasks](https://github.com/0-8-4/miui-auto-tasks) 项目修改。

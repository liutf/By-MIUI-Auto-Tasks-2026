"""扫码登录完整流程：生成二维码 -> 等待扫码 -> 写入 cookie -> 测试签到。

用法（在容器内，仓库根目录）：
    python qr_login_full.py

前提：data/config.yaml 已填好 uid/password/api_key（cookie 可留空）。
运行后会把二维码 PNG 写到 data/qr_login.png，并在终端打印字符二维码。
"""
import asyncio
import time

import qrcode

import utils.api.login as login_mod
from utils.api.login import Login
from utils.config import ConfigManager, write_plugin_data
from utils.logger import log
from utils.request import get

CHECK_HEADERS = {
    "Accept": "application/json, text/plain, */*",
    "Referer": "https://account.xiaomi.com/",
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36 Edg/120.0.0.0",
    "X-Requested-With": "XMLHttpRequest",
}

# 让 qr_login() 在打印字符二维码的同时，额外保存一份 PNG 供手机扫描
_orig_generate = login_mod.generate_qrcode


def _generate_and_save(url):
    _orig_generate(url)
    try:
        qr = qrcode.QRCode(version=1, error_correction=qrcode.constants.ERROR_CORRECT_L, box_size=10, border=4)
        qr.add_data(url)
        qr.make(fit=True)
        qr.make_image(fill_color="black", back_color="white").save("/srv/data/qr_login.png")
        log.info("二维码图片已保存: data/qr_login.png")
    except Exception as exc:  # noqa: BLE001
        log.warning(f"PNG 保存失败（不影响扫码）: {exc}")


login_mod.generate_qrcode = _generate_and_save


async def main():
    account = ConfigManager.data_obj.accounts[0]
    login_obj = Login(account)

    # 1) 生成二维码并拿到轮询 URL
    check_url = await login_obj.qr_login()

    # 2) 等待手机扫码确认（最长 180 秒）
    log.info("请用小米社区 App 扫描二维码并在手机上确认登录，最长等待 180 秒")
    deadline = time.time() + 180
    user_id = pass_token = None
    while time.time() < deadline:
        try:
            response = await get(check_url, headers=CHECK_HEADERS)
            data = response.text.replace("&&&START&&&", "")
            import orjson
            data = orjson.loads(data)
            if data.get("passToken"):
                user_id = str(data.get("userId"))
                pass_token = data["passToken"]
                log.success("扫码成功，已获取 passToken")
                break
            log.debug(f"等待扫码... 状态: {data.get('code')} {data.get('description')}")
        except Exception as exc:  # noqa: BLE001
            log.debug(f"轮询异常: {type(exc).__name__}")
        await asyncio.sleep(2)

    if not pass_token:
        log.error("扫码超时或失败，请重新运行")
        return

    # 3) 用 passToken 换取签到 cookie 并写入配置
    cookies = await login_obj.get_cookies_by_passtk(user_id, pass_token)
    cookies["passToken"] = pass_token
    account.cookies = cookies
    account.uid = user_id
    write_plugin_data()
    log.success(f"Cookie 已写入 data/config.yaml，字段: {list(cookies.keys())}")

    # 4) 测试签到任务状态
    from utils.api.sign import BaseSign
    status = await BaseSign(account).check_daily_tasks()
    log.info(f"每日任务状态: {[t.name for t in status] if status else '获取失败/为空'}")


if __name__ == "__main__":
    asyncio.run(main())

"""等待扫码登录，拿到 cookie 后写入配置并触发签到测试。"""
import asyncio
import time
from utils.request import get
from utils.api.login import Login
from utils.config import ConfigManager, write_plugin_data
from utils.logger import log

CHECK_URL = open('/tmp/qr_login_url.txt').read().strip()
HEADERS = {
    'Accept': 'application/json, text/plain, */*',
    'Referer': 'https://account.xiaomi.com/',
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36 Edg/120.0.0.0',
    'X-Requested-With': 'XMLHttpRequest',
}

async def main():
    account = ConfigManager.data_obj.accounts[0]
    login_obj = Login(account)
    log.info(f'开始轮询扫码状态，最长等待 180 秒')
    deadline = time.time() + 180
    user_id = pass_token = None
    while time.time() < deadline:
        try:
            response = await get(CHECK_URL, headers=HEADERS)
            result = response.text.replace('&&&START&&&', '')
            import orjson
            data = orjson.loads(result)
            if data.get('passToken'):
                user_id = str(data.get('userId'))
                pass_token = data['passToken']
                log.success('扫码成功，已获取 passToken')
                break
            else:
                log.debug(f'等待扫码... 状态: {data.get("code")} {data.get("description")}')
        except Exception as e:
            log.debug(f'轮询异常: {type(e).__name__}')
        await asyncio.sleep(2)

    if not pass_token:
        log.error('扫码超时或失败')
        return

    cookies = await login_obj.get_cookies_by_passtk(user_id, pass_token)
    cookies['passToken'] = pass_token
    account.cookies = cookies
    account.uid = user_id
    write_plugin_data()
    log.success(f'Cookie 已写入配置。拿到的 cookie 字段: {list(cookies.keys())}')
    log.info('现在测试签到接口...')
    from utils.api.sign import BaseSign
    task_status = await BaseSign(account).check_daily_tasks()
    log.info(f'每日任务状态: {[t.name for t in task_status] if task_status else "获取失败/为空"}')

if __name__ == '__main__':
    asyncio.run(main())

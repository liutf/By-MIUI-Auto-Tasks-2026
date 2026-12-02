FROM python:3.13-slim

WORKDIR /srv

# 系统依赖：qrcode 生成二维码需要 libjpeg/zlib
RUN apt-get update && apt-get install -y --no-install-recommends \
    libjpeg62-turbo zlib1g && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

ENV TZ=Asia/Shanghai
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime

CMD ["python", "miuitask.py"]

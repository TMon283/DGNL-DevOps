#!/bin/sh
# Mục 4.1.2 – chạy trang tĩnh bằng image nginx có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.
#!/bin/sh
set -eu

SITE_DIR="$(pwd)/intern/site"

if [ ! -d "$SITE_DIR" ]; then
    echo "Error: intern/site does not exist"
    exit 1
fi

docker rm -f web-tinh >/dev/null 2>&1 || true

docker run -d \
  --name web-tinh \
  --restart unless-stopped \
  -p 8082:80 \
  -v "$SITE_DIR:/usr/share/nginx/html:ro" \
  nginx:1.26-alpine
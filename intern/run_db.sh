#!/bin/sh
# Mục 4.1.3 – chạy PostgreSQL bằng image có sẵn.
# Chạy lại nhiều lần không lỗi: xoá container cũ cùng tên (nếu có) trước khi tạo mới.
# Dữ liệu nằm trong volume pgdata-km nên không mất khi xoá container.
docker rm -f pg-khuyen-mai >/dev/null 2>&1 || true

docker run -d \
  --name pg-khuyen-mai \
  --restart unless-stopped \
  -e POSTGRES_DB=khuyenmai \
  -e POSTGRES_USER=km \
  -e POSTGRES_PASSWORD=km2026 \
  -p 5434:5432 \
  -v pgdata-km:/var/lib/postgresql/data \
  postgres:16-alpine

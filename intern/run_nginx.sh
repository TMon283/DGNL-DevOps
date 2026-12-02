#!/bin/sh
# Mục 4.1.2 – chạy trang tĩnh bằng image nginx có sẵn. Viết lệnh bên dưới.
# Script phải chạy được nhiều lần liên tiếp mà không lỗi.
curl -fsS http://localhost:8082/
docker inspect -f '{{.HostConfig.RestartPolicy.Name}} {{(index .Mounts 0).RW}}' trang-gioi-thieu
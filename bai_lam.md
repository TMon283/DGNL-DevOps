# Bài làm DevOps – ShopLite

Họ tên: Hoàng Thái Minh
Mã sinh viên: HN-K24-077
Lớp: HN-K24-CNTT4
Repository: https://github.com/TMon283/DGNL-DevOps

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [ ] 4.1.1 Git  - [ ] 4.1.2 Nginx  - [ ] 4.1.3 PostgreSQL
- [ ] 4.2.1 Dockerfile  - [ ] 4.2.2 docker-compose  - [ ] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | `db` thoát ngay, `docker compose -f junior/docker-compose.yml logs db`: *Database is uninitialized and superuser password is not specified* | `db` đọc `${POSTGRES_PASSWORD}` nhưng `junior/.env` chỉ có khoá `DB_PASSWORD` → mật khẩu rỗng | Đổi thành `POSTGRES_PASSWORD: ${DB_PASSWORD}` (db và app dùng chung một khoá) | `docker compose -f junior/docker-compose.yml config \| grep PASSWORD`; `... ps` thấy db `Up (healthy)` |
| 2 | `app` khởi động lỗi, log app: `UnknownHostException: postgres` / *Connection refused* | `DB_HOST: postgres` nhưng tên dịch vụ là `db` (DNS trong network compose theo tên dịch vụ) | `DB_HOST: db`, thêm `DB_PORT: "5432"` | `docker compose -f junior/docker-compose.yml logs app` thấy *Started ShopLiteApplication* |
| 3 | `proxy` thoát ngay, log proxy: `"server" directive is not allowed here in /etc/nginx/nginx.conf` | File chỉ chứa khối `server {}` nhưng lại được mount đè lên `/etc/nginx/nginx.conf` (file gốc cần có `events`/`http`) | Mount vào `/etc/nginx/conf.d/default.conf` | `docker compose -f junior/docker-compose.yml exec proxy nginx -t` |
| 4 | Sau khi proxy chạy, `curl localhost:8080/api/products` trả 502, log: `host not found in upstream "shop-app"` | `proxy_pass http://shop-app:8080` – không có dịch vụ nào tên `shop-app` | `proxy_pass http://app:8080;` (không đổi tên dịch vụ) | `curl -i http://localhost:8080/api/products` → 200 |
| 5 | Lần đầu chạy trên volume trống, app lỗi kết nối DB rồi mới lên sau khi restart | `depends_on: [db]` chỉ đợi container *start*, không đợi Postgres sẵn sàng; lúc init, Postgres chạy server tạm (chỉ unix socket) rồi restart | Healthcheck db `pg_isready -h 127.0.0.1 ...` (qua TCP nên server tạm không tính), app `depends_on: db: condition: service_healthy` | `docker compose -f junior/docker-compose.yml down -v` rồi `up -d --build`; `docker inspect --format '{{.RestartCount}}' shoplite-km-app-1` = 0 |
| 6 | Không có trạng thái healthy; proxy có thể lên trước app | Thiếu healthcheck cho app, proxy không chờ app | Healthcheck app `wget -q -O /dev/null http://localhost:8080/actuator/health` (actuator trả 503 khi DOWN); proxy `depends_on: app: service_healthy`; `restart` cho các dịch vụ | `docker compose -f junior/docker-compose.yml ps` → db, app `(healthy)`; `curl http://localhost:8080/actuator/health` có `"status":"UP"` và `db` UP |

### Pipeline phát hành (release.yml): lỗi đã sửa

| # | Hiện tượng | Nguyên nhân | Cách sửa |
|---|---|---|---|
| 1 | Push tag `release-1` không chạy workflow nào (tab Actions trống) | `on.push.branches: release-*` – bắt nhánh, không bắt tag | `on.push.tags: ['release-*']` |
| 2 | Bước Test: `./gradlew: No such file or directory` | `gradlew` nằm trong `app/`, workflow chạy ở thư mục gốc | `working-directory: app` (+ `chmod +x gradlew`) |
| 3 | Biên dịch lỗi *invalid source release: 17* / Spring Boot 3 không chạy trên Java 11 | `java-version: '11'`, dự án dùng toolchain 17 | `java-version: '17'` |
| 4 | Build image: *failed to read dockerfile: open Dockerfile: no such file* | `context: .` nhưng Dockerfile ở `app/` | `context: ./app` |
| 5 | Push lên GHCR: *denied: installation not allowed to Create organization package* / 403 | `GITHUB_TOKEN` mặc định không có quyền ghi packages | Thêm `permissions: packages: write, contents: read` |
| 6 | *invalid reference format: repository name must be lowercase* | `github.repository_owner` = `TMon283` có chữ hoa | Bước tạo `OWNER=${GITHUB_REPOSITORY_OWNER,,}` rồi dùng `ghcr.io/${{ env.OWNER }}/shoplite-km:${{ github.ref_name }}` |

Kiểm chứng: `git tag release-1 && git push origin release-1` → tab Actions xanh; đặt package Public; `docker run -e SPRING_PROFILES_ACTIVE=local -p 8080:8080 ghcr.io/tmon283/shoplite-km:release-1` rồi `curl localhost:8080/actuator/health`.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Viết `run_db.sh` chạy lại được nhiều lần | `docker rm -f` container cũ rồi `docker run` với volume có tên | Giữ: volume có tên nên xoá container không mất dữ liệu |
| 2 | Dockerfile nhiều giai đoạn < 300 MB, user thường | Build bằng `gradle:8.10.2-jdk17`, chạy bằng `eclipse-temurin:17-jre-alpine`, `adduser shop` | Giữ bản alpine: bản JRE jammy + jar vượt 300 MB. Kiểm tra bằng `docker images shoplite` |
| 3 | Chẩn đoán vì sao `junior/` không lên | Liệt kê 6 lỗi ở bảng trên | Giữ; tự kiểm chứng từng lỗi bằng `logs`/`ps`/`curl` |
| 4 | Healthcheck db | `pg_isready -U ...` | Sửa thành `pg_isready -h 127.0.0.1 ...`: không có `-h` thì server tạm lúc init vẫn trả "ready" qua unix socket → app vẫn có thể lỗi lần đầu |
| 5 | Sửa `release.yml` | 6 lỗi ở bảng trên | Giữ; bỏ gợi ý dùng PAT riêng vì `GITHUB_TOKEN` + `packages: write` là đủ |

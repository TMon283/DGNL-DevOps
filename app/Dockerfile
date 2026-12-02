# ---- Giai đoạn 1: build jar bằng Gradle + JDK 17 ----
FROM gradle:8.10.2-jdk17 AS build
WORKDIR /src
# Tải thư viện trước để tận dụng cache layer khi chỉ sửa mã nguồn
COPY build.gradle settings.gradle ./
RUN gradle dependencies --no-daemon > /dev/null 2>&1 || true
COPY src ./src
# Test đã chạy trong CI, ở đây chỉ đóng gói
RUN gradle bootJar --no-daemon -x test

# ---- Giai đoạn 2: chỉ JRE 17 + jar (alpine để image < 300 MB) ----
FROM eclipse-temurin:17-jre-alpine
RUN addgroup -S shop && adduser -S -G shop shop
WORKDIR /app
COPY --from=build --chown=shop:shop /src/build/libs/shoplite.jar app.jar
USER shop
EXPOSE 8080
ENTRYPOINT ["java", "-jar", "/app/app.jar"]

#!/bin/bash
# 02 安装运行时：JDK17 + MySQL8 + Nginx
set -u
echo "===== dnf 安装 ====="
sudo dnf install -y java-17-openjdk-headless nginx mysql-server 2>&1 | tail -8
echo "===== 版本 ====="
java -version 2>&1 | head -2
nginx -v 2>&1
mysqld --version
echo "===== 启动服务 ====="
sudo systemctl enable --now mysqld 2>&1 | tail -2
sudo systemctl enable --now nginx 2>&1 | tail -2
sudo systemctl is-active mysqld nginx
echo "===== 监听端口 ====="
sudo ss -lntp | grep -E ':(3306|80)\b' || true
echo "===== 内存 ====="
free -m | sed -n '2,3p'

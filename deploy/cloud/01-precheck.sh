#!/bin/bash
# 01 预检：swap、软件源可用包
set -u
echo "===== 内存 / swap ====="
if ! swapon --show | grep -q swap; then
  sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile && sudo mkswap -q /swapfile && sudo swapon /swapfile
  echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab >/dev/null
  echo "swap 已创建"
fi
free -m | sed -n '1,3p'
echo "===== 软件源中的候选包 ====="
sudo dnf -q --showduplicates list available 'mysql*' 'nginx' 'java-17-openjdk*' 2>/dev/null | grep -Ei '^(mysql|nginx|java-17)' | head -20
echo "===== 已安装相关包 ====="
rpm -qa | grep -Ei 'mysql|mariadb|nginx|java-17|tomcat' || echo none
echo "===== SELinux ====="
getenforce 2>/dev/null || echo "无 selinux 工具"

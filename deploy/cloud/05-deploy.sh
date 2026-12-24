#!/bin/bash
# 05 部署应用：war + systemd + nginx
set -u

echo "===== 修正环境变量键名（DB_PWD -> DB_PASSWORD）====="
sudo sed -i 's/^DB_PWD=/DB_PASSWORD=/' /opt/bioinfo/db.env
sudo sed -i '/^DB_USER=/!b' /opt/bioinfo/db.env
sudo cat /opt/bioinfo/db.env | sed 's/\(PASSWORD=\).*/\1***/'

echo "===== 部署 war ====="
sudo install -o tomcat -g tomcat -m 640 /tmp/bioinfo.war /opt/tomcat/webapps/bioinfo.war
sudo ls -lh /opt/tomcat/webapps/

echo "===== systemd 单元 ====="
sudo install -o root -g root -m 644 /tmp/tomcat.service /etc/systemd/system/tomcat.service
sudo systemctl daemon-reload
sudo systemctl enable --now tomcat 2>&1 | tail -2
sleep 20
sudo systemctl is-active tomcat
sudo ss -lntp | grep 8080 || echo "8080 未监听"

echo "===== Tomcat 本地直连测试 ====="
for u in /bioinfo/tools /bioinfo/tool?id=1 /bioinfo/login; do
  code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:8080$u")
  echo "$u -> $code"
done

echo "===== Nginx 配置 ====="
sudo rm -f /etc/nginx/conf.d/default.conf
sudo install -o root -g root -m 644 /tmp/nginx-bioinfo.conf /etc/nginx/conf.d/bioinfo.conf
sudo nginx -t 2>&1
sudo systemctl reload nginx

echo "===== 经 Nginx 测试 ====="
for u in / /bioinfo/tools "/bioinfo/tools?cat=3" "/bioinfo/tools?q=%E7%BB%84%E8%A3%85" /bioinfo/tool?id=1 /bioinfo/login; do
  code=$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1$u")
  echo "$u -> $code"
done
curl -s http://127.0.0.1/bioinfo/tools | grep -c 'BWA' | sed 's/^/首页出现 BWA 次数: /'
curl -s http://127.0.0.1/bioinfo/tools | grep -o '课程作业' | head -1

echo "===== firewalld ====="
sudo systemctl is-active firewalld 2>/dev/null || echo "firewalld 未启用"
sudo firewall-cmd --list-ports 2>/dev/null || true

echo "===== 资源占用 ====="
free -m | sed -n '2,3p'

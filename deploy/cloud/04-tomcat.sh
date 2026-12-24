#!/bin/bash
# 04 安装 Tomcat 11（二进制发行版，非 Windows 包）
set -u
VER=11.0.25

echo "===== 关闭 mysqlx（33060 不对外）====="
sudo sed -i '/^mysqlx=/d' /etc/my.cnf.d/bioinfo.cnf
echo "mysqlx=0" | sudo tee -a /etc/my.cnf.d/bioinfo.cnf >/dev/null
sudo systemctl restart mysqld
sleep 3
sudo ss -lntp | grep -E '3306|33060' || echo "无 3306 监听?"

echo "===== 下载 Tomcat ${VER} ====="
cd /tmp
URLS="
https://dlcdn.apache.org/tomcat/tomcat-11/v${VER}/bin/apache-tomcat-${VER}.tar.gz
https://mirrors.aliyun.com/apache/tomcat/tomcat-11/v${VER}/bin/apache-tomcat-${VER}.tar.gz
https://archive.apache.org/dist/tomcat/tomcat-11/v${VER}/bin/apache-tomcat-${VER}.tar.gz
"
ok=0
for u in $URLS; do
  echo "尝试 $u"
  if curl -fsSL --max-time 180 -o "apache-tomcat-${VER}.tar.gz" "$u"; then ok=1; echo "下载成功: $u"; break; fi
done
if [ "$ok" = "0" ]; then echo "下载失败，需要本机上传"; exit 2; fi
ls -lh "apache-tomcat-${VER}.tar.gz"

echo "===== 解压到 /opt/tomcat ====="
sudo rm -rf /opt/tomcat /tmp/apache-tomcat-${VER}
tar -xzf "apache-tomcat-${VER}.tar.gz" -C /tmp
sudo mv "/tmp/apache-tomcat-${VER}" /opt/tomcat
sudo useradd -r -s /sbin/nologin tomcat 2>/dev/null || true
sudo rm -rf /opt/tomcat/webapps/*
sudo chown -R tomcat:tomcat /opt/tomcat
sudo chmod -R u+rwX /opt/tomcat
ls /opt/tomcat
/opt/tomcat/bin/version.sh 2>&1 | head -6

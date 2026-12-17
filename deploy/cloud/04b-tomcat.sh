#!/bin/bash
# 04b 安装 Tomcat 11.0.30（当前发布版）
set -u
VER=11.0.30
cd /tmp
ok=0
for u in \
  "https://mirrors.aliyun.com/apache/tomcat/tomcat-11/v${VER}/bin/apache-tomcat-${VER}.tar.gz" \
  "https://dlcdn.apache.org/tomcat/tomcat-11/v${VER}/bin/apache-tomcat-${VER}.tar.gz" ; do
  echo "尝试 $u"
  if curl -fsSL --max-time 240 -o "apache-tomcat-${VER}.tar.gz" "$u"; then ok=1; break; fi
done
if [ "$ok" = "0" ]; then echo "下载失败"; exit 2; fi
ls -lh "apache-tomcat-${VER}.tar.gz"
sha_var=$(sha512sum "apache-tomcat-${VER}.tar.gz" | cut -c1-32); echo "sha512 前32位: $sha_var"

sudo rm -rf /opt/tomcat "/tmp/apache-tomcat-${VER}"
tar -xzf "apache-tomcat-${VER}.tar.gz" -C /tmp
sudo mv "/tmp/apache-tomcat-${VER}" /opt/tomcat
sudo useradd -r -s /sbin/nologin tomcat 2>/dev/null || true
sudo rm -rf /opt/tomcat/webapps/*
sudo chown -R tomcat:tomcat /opt/tomcat
sudo chmod -R u+rwX,go-rwx /opt/tomcat
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk
/opt/tomcat/bin/version.sh 2>&1 | grep -E 'Server version|JVM Version'

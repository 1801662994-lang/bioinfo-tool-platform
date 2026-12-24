#!/bin/bash
# 21 新主机 Tomcat 11 部署：下载、目录、systemd、war 部署、8080 收敛
set -u
log(){ echo "[$(date '+%F %T')] $*"; }
V=11.0.30
URL="https://mirrors.aliyun.com/apache/tomcat/tomcat-11/v${V}/bin/apache-tomcat-${V}.tar.gz"

log "1/6 下载 Tomcat ${V}"
cd /tmp
if [ ! -s tomcat.tar.gz ]; then
  curl -fsSL --max-time 240 -o tomcat.tar.gz "$URL" || { echo "下载失败"; exit 1; }
fi
ls -lh tomcat.tar.gz

log "2/6 解压到 /opt/tomcat"
rm -rf /opt/tomcat /opt/apache-tomcat-${V}
tar -xzf tomcat.tar.gz -C /opt
mv /opt/apache-tomcat-${V} /opt/tomcat

log "3/6 建 tomcat 服务账号（禁止登录）"
id tomcat >/dev/null 2>&1 || useradd -r -s /sbin/nologin -M tomcat
chown -R tomcat:tomcat /opt/tomcat

log "4/6 server.xml：8080 只绑 127.0.0.1"
python3 - <<'PY'
p = '/opt/tomcat/conf/server.xml'
s = open(p).read()
if 'address="127.0.0.1"' not in s:
    s = s.replace('<Connector port="8080"', '<Connector port="8080" address="127.0.0.1"', 1)
    open(p, 'w').write(s)
    print('已绑定 127.0.0.1')
else:
    print('已绑定，跳过')
PY

log "5/6 部署 war"
rm -rf /opt/tomcat/webapps/bioinfo /opt/tomcat/webapps/bioinfo.war
cp /tmp/bioinfo.war /opt/tomcat/webapps/
chown tomcat:tomcat /opt/tomcat/webapps/bioinfo.war

log "6/6 systemd 单元与启动"
cat > /etc/systemd/system/tomcat.service <<'UNIT'
[Unit]
Description=Apache Tomcat 11 (BioTools)
After=network.target mysqld.service
Wants=mysqld.service

[Service]
Type=forking
User=tomcat
Group=tomcat
EnvironmentFile=/opt/bioinfo/db.env
Environment="JAVA_HOME=/usr/lib/jvm/jre-17"
Environment="CATALINA_HOME=/opt/tomcat"
Environment="CATALINA_BASE=/opt/tomcat"
Environment="CATALINA_PID=/opt/tomcat/temp/tomcat.pid"
Environment="JAVA_OPTS=-Xms128m -Xmx384m -Dfile.encoding=UTF-8"
ExecStart=/opt/tomcat/bin/startup.sh
ExecStop=/opt/tomcat/bin/shutdown.sh
Restart=on-failure
RestartSec=10
SuccessExitStatus=143

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now tomcat
sleep 22
echo -n "tomcat 状态: "; systemctl is-active tomcat
echo "监听面:"; ss -lntp | grep -E ':(8080|8005)' || true
echo "本地 8080 -> $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8080/bioinfo/tools)"
echo "首页 BWA 次数: $(curl -s http://127.0.0.1:8080/bioinfo/tools | grep -c BWA)"
echo "=== 启动日志尾部 ==="
tail -5 /opt/tomcat/logs/catalina.out 2>/dev/null

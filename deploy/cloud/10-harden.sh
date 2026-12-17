#!/bin/bash
# 10 收尾加固：8080 只绑本机、部署备忘、监听面清点
set -u

echo "===== 1) 8080 绑定 127.0.0.1 ====="
sudo python3 - <<'PY'
p = '/opt/tomcat/conf/server.xml'
s = open(p).read()
if 'address="127.0.0.1"' in s:
    print('已绑定，跳过')
else:
    n = s.count('<Connector port="8080"')
    s = s.replace('<Connector port="8080"', '<Connector port="8080" address="127.0.0.1"', 1)
    open(p, 'w').write(s)
    print(f'替换 {n} 处中的 1 处')
PY
sudo systemctl restart tomcat
sleep 22
sudo systemctl is-active tomcat
echo "--- 监听面 ---"
sudo ss -lntp | grep -E ':(80|443|8080|3306)\b' || true
echo "经 Nginx /bioinfo/tools -> $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1/bioinfo/tools)"

echo "===== 2) 写部署备忘 ====="
sudo tee /opt/bioinfo/README-deploy.md >/dev/null <<'MD'
# 云端部署备忘（自动生成）

| 项 | 值 |
| --- | --- |
| 应用 | 生物信息学工具资源管理平台 BioTools |
| 访问 | http://<EIP>/bioinfo/tools （Nginx:80 → Tomcat:127.0.0.1:8080） |
| 应用目录 | /opt/tomcat（systemd 单元 tomcat.service，用户 tomcat） |
| war | /opt/tomcat/webapps/bioinfo.war |
| 数据库 | MySQL 8.0，库 bioinfo_db，仅 127.0.0.1 |
| 应用账号 | bioinfo_app（仅 SELECT/INSERT/UPDATE/DELETE） |
| 口令存放 | /opt/bioinfo/db.env（600），root 口令在 /root/.my.cnf（600） |
| 备份 | /opt/bioinfo/backup_db.sh，cron 每天 03:10，产物 /var/backups/bioinfo，保留 14 天 |
| 日志 | /var/log/nginx/bioinfo.*.log、/opt/tomcat/logs/、/var/log/bioinfo_backup.log，logrotate 14 天 |
| 常用命令 | systemctl {status,restart} tomcat；nginx -t && systemctl reload nginx；tail -f /opt/tomcat/logs/catalina.out |
MD
sudo chmod 644 /opt/bioinfo/README-deploy.md

echo "===== 3) 完整监听清单 ====="
sudo ss -lntp | awk 'NR==1 || /LISTEN/'

echo "===== 4) 资源 ====="
free -m | sed -n '2,3p'
df -h / | tail -1

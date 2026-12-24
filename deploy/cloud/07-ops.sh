#!/bin/bash
# 07 真实 IP 透传、每日备份、日志轮转
set -u

echo "===== 1) Tomcat 识别 Nginx 传来的真实 IP ====="
sudo python3 - <<'PY'
p = '/opt/tomcat/conf/server.xml'
s = open(p).read()
valve = '      <Valve className="org.apache.catalina.valves.RemoteIpValve" remoteIpHeader="X-Forwarded-For" protocolHeader="X-Forwarded-Proto" />\n      </Host>'
if 'RemoteIpValve' in s:
    print('已存在 RemoteIpValve，跳过')
else:
    s = s.replace('</Host>', valve, 1)
    open(p, 'w').write(s)
    print('已插入 RemoteIpValve')
PY
sudo systemctl restart tomcat
sleep 20
sudo systemctl is-active tomcat

echo "===== 2) 备份脚本 ====="
sudo tee /opt/bioinfo/backup_db.sh >/dev/null <<'SH'
#!/bin/bash
# 每日全量备份 bioinfo_db，保留 14 天
set -u
BACKUP_DIR=/var/backups/bioinfo
DATE=$(date +%F_%H%M)
mkdir -p "$BACKUP_DIR" && chmod 700 "$BACKUP_DIR"
mysqldump --single-transaction --quick --routines --events --default-character-set=utf8mb4 bioinfo_db \
  | gzip > "$BACKUP_DIR/bioinfo_db_${DATE}.sql.gz"
SIZE=$(du -h "$BACKUP_DIR/bioinfo_db_${DATE}.sql.gz" | cut -f1)
find "$BACKUP_DIR" -name 'bioinfo_db_*.sql.gz' -mtime +14 -delete
echo "$(date '+%F %T') backup ok size=${SIZE}" >> /var/log/bioinfo_backup.log
SH
sudo chmod 750 /opt/bioinfo/backup_db.sh
sudo chown root:root /opt/bioinfo/backup_db.sh

echo "===== 3) 立即执行一次备份 ====="
sudo /opt/bioinfo/backup_db.sh
sudo ls -lh /var/backups/bioinfo/
sudo tail -2 /var/log/bioinfo_backup.log

echo "===== 4) 备份校验（能否解压、含多少条 INSERT）====="
BK=$(sudo ls -t /var/backups/bioinfo/*.sql.gz | head -1)
echo "备份文件: $BK"
sudo zcat "$BK" | grep -c 'INSERT INTO' | sed 's/^/INSERT 语句数: /'
sudo zcat "$BK" | head -3

echo "===== 5) cron 定时 ====="
( sudo crontab -l 2>/dev/null | grep -v backup_db.sh ; echo '10 3 * * * /opt/bioinfo/backup_db.sh' ) | sudo crontab -
sudo crontab -l

echo "===== 6) 日志轮转 ====="
sudo tee /etc/logrotate.d/bioinfo >/dev/null <<'LR'
/var/log/nginx/bioinfo.*.log {
    daily
    rotate 14
    compress
    delaycompress
    missingok
    notifempty
    create 0640 nginx adm
    sharedscripts
    postrotate
        /usr/sbin/nginx -s reopen >/dev/null 2>&1 || true
    endscript
}

/opt/tomcat/logs/catalina.out
/opt/tomcat/logs/localhost_access_log.*.txt {
    daily
    rotate 14
    compress
    delaycompress
    missingok
    notifempty
    copytruncate
}

/var/log/bioinfo_backup.log {
    monthly
    rotate 6
    compress
    missingok
    notifempty
    create 0640 root root
}
LR
sudo logrotate -d /etc/logrotate.d/bioinfo 2>&1 | grep -E 'considering|log needs|error' | head -8
echo "===== 完成 ====="

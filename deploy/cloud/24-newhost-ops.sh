#!/bin/bash
# 24 新主机运维：清 nginx 冲突、日志轮转、每日备份、裁剪 Tomcat 默认应用
set -u
log(){ echo "[$(date '+%F %T')] $*"; }

log "1/6 修正 .my.cnf 端口（3307）"
grep -q '^port' /root/.my.cnf || sed -i '/^\[client\]/a port=3307' /root/.my.cnf
mysql -N -e "SELECT 'root 客户端可用' AS s;"

log "2/6 移除 nginx.conf 中残留的默认 80 server 块"
python3 - <<'PY'
p = '/etc/nginx/nginx.conf'
lines = open(p).read().split('\n')
out, i, removed = [], 0, 0
while i < len(lines):
    if lines[i].strip() == 'server {' and any('listen' in l and ':80' in l or 'listen       80' in l for l in lines[i:i+5]):
        depth, j = 0, i
        while j < len(lines):
            depth += lines[j].count('{') - lines[j].count('}')
            j += 1
            if depth == 0:
                break
        i, removed = j, removed + 1
        continue
    out.append(lines[i])
    i += 1
open(p, 'w').write('\n'.join(out))
print('移除块数:', removed)
PY
nginx -t 2>&1 | tail -2
systemctl reload nginx
echo "80  -> $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1/bioinfo/tools)"
echo "443 -> $(curl -sk -o /dev/null -w '%{http_code}' https://127.0.0.1/bioinfo/tools)"

log "3/6 日志轮转（保留 14 天）"
cat > /etc/logrotate.d/bioinfo <<'LR'
/var/log/nginx/bioinfo.access.log /var/log/nginx/bioinfo.error.log {
    daily
    rotate 14
    compress
    delaycompress
    missingok
    notifempty
    sharedscripts
    postrotate
        [ -f /run/nginx.pid ] && kill -USR1 $(cat /run/nginx.pid)
    endscript
}

/opt/tomcat/logs/catalina.out {
    daily
    rotate 14
    compress
    copytruncate
    missingok
    notifempty
}

/var/log/bioinfo_backup.log {
    weekly
    rotate 6
    compress
    missingok
    notifempty
}
LR
logrotate -d /etc/logrotate.d/bioinfo 2>&1 | grep -E 'considering|error' | head -6

log "4/6 每日备份脚本 + cron"
cat > /opt/bioinfo/backup_db.sh <<'SH'
#!/bin/bash
# 每日全量备份 bioinfo_db（自包含），保留 14 天
set -u
BACKUP_DIR=/var/backups/bioinfo
DATE=$(date +%F_%H%M)
mkdir -p "$BACKUP_DIR" && chmod 700 "$BACKUP_DIR"
mysqldump --databases bioinfo_db --single-transaction --quick --routines --events \
  --set-gtid-purged=OFF --default-character-set=utf8mb4 \
  | gzip > "$BACKUP_DIR/bioinfo_db_${DATE}.sql.gz"
SIZE=$(du -h "$BACKUP_DIR/bioinfo_db_${DATE}.sql.gz" | cut -f1)
find "$BACKUP_DIR" -name 'bioinfo_db_*.sql.gz' -mtime +14 -delete
echo "$(date '+%F %T') backup ok size=${SIZE}" >> /var/log/bioinfo_backup.log
SH
chmod 750 /opt/bioinfo/backup_db.sh
echo "10 3 * * * root /opt/bioinfo/backup_db.sh" > /etc/cron.d/bioinfo
chmod 644 /etc/cron.d/bioinfo
systemctl enable --now crond 2>&1 | tail -1

log "5/6 立即执行一次备份并验证内容"
/opt/bioinfo/backup_db.sh
BK=$(ls -t /var/backups/bioinfo/*.sql.gz | head -1)
ls -lh "$BK"
echo "备份内建库语句: $(zcat "$BK" | grep -c 'CREATE DATABASE')"
echo "备份内 INSERT 数: $(zcat "$BK" | grep -c 'INSERT INTO')"
cat /var/log/bioinfo_backup.log

log "6/6 裁剪 Tomcat 自带示例应用（减小攻击面）"
rm -rf /opt/tomcat/webapps/docs /opt/tomcat/webapps/examples /opt/tomcat/webapps/manager /opt/tomcat/webapps/host-manager
systemctl restart tomcat
sleep 22
echo -n "tomcat: "; systemctl is-active tomcat
echo "应用根目录: $(ls /opt/tomcat/webapps | tr '\n' ' ')"
echo "http  -> $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1/bioinfo/tools)"
echo "https -> $(curl -sk -o /dev/null -w '%{http_code}' https://127.0.0.1/bioinfo/tools)"
echo "首页 BWA 次数: $(curl -sk https://127.0.0.1/bioinfo/tools | grep -c BWA)"

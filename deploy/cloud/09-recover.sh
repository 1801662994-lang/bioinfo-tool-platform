#!/bin/bash
# 09 修正备份脚本（自包含建库语句）并重建数据、重跑演练
set -u
log(){ echo "[$(date '+%F %T')] $*"; }

log "1/6 修正备份脚本：加 --databases 让备份自带 CREATE DATABASE/USE"
sudo tee /opt/bioinfo/backup_db.sh >/dev/null <<'SH'
#!/bin/bash
# 每日全量备份 bioinfo_db（自包含，恢复时无需指定库），保留 14 天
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
sudo chmod 750 /opt/bioinfo/backup_db.sh

log "2/6 从原始 SQL 重建数据库"
sudo mysql < /tmp/schema.sql
sudo mysql < /tmp/seed_data.sql
sudo mysql < /tmp/seed_admin.sql
sudo mysql -N -e "SELECT CONCAT('tools=',COUNT(*)) FROM bioinfo_db.bio_tool; SELECT CONCAT('cats=',COUNT(*)) FROM bioinfo_db.bio_category; SELECT CONCAT('users=',COUNT(*)) FROM bioinfo_db.sys_user;"

log "3/6 重新备份（验证文件头含 CREATE DATABASE）"
sudo /opt/bioinfo/backup_db.sh
BK=$(sudo bash -c 'ls -t /var/backups/bioinfo/*.sql.gz | head -1')
log "备份文件: $BK"
sudo zcat "$BK" | grep -m2 -E 'CREATE DATABASE|^USE '

log "4/6 演练：再删库一次"
sudo systemctl stop tomcat
sudo mysql -e "DROP DATABASE IF EXISTS bioinfo_db;"
sudo bash -c "zcat '$BK' | mysql" && log "从备份恢复成功"

log "5/6 校验"
sudo mysql -N -e "SELECT CONCAT('tools=',COUNT(*)) FROM bioinfo_db.bio_tool; SELECT CONCAT('cats=',COUNT(*)) FROM bioinfo_db.bio_category; SELECT CONCAT('users=',COUNT(*)) FROM bioinfo_db.sys_user; SELECT CONCAT('id=1 -> ', name) FROM bioinfo_db.bio_tool WHERE id=1;"

log "6/6 重启应用"
sudo systemctl start tomcat
sleep 22
sudo systemctl is-active tomcat
echo "经 Nginx /bioinfo/tools -> $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1/bioinfo/tools)"
echo "首页 BWA 出现次数: $(curl -s http://127.0.0.1/bioinfo/tools | grep -c BWA)"
log "完成"

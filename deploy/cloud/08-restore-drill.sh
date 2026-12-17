#!/bin/bash
# 08 恢复演练：停应用 -> 现场快照 -> 删库 -> 从备份重建 -> 校验 -> 恢复服务
set -u
log(){ echo "[$(date '+%F %T')] $*"; }

log "恢复前数据量"
sudo mysql -N -e "SELECT CONCAT('tools=',COUNT(*)) FROM bioinfo_db.bio_tool; SELECT CONCAT('cats=',COUNT(*)) FROM bioinfo_db.bio_category;"

log "1/7 停止应用"
sudo systemctl stop tomcat
sleep 3

log "2/7 现场快照（演练前再备一次）"
sudo /opt/bioinfo/backup_db.sh
BK=$(sudo bash -c 'ls -t /var/backups/bioinfo/*.sql.gz | head -1')
log "使用备份文件: $BK"
sudo ls -lh "$BK"
echo "备份内 INSERT 语句数: $(sudo zcat "$BK" | grep -c 'INSERT INTO')"

log "3/7 模拟故障：删除数据库"
sudo mysql -e "DROP DATABASE IF EXISTS bioinfo_db;"
sudo mysql -N -e "SHOW DATABASES LIKE 'bioinfo_db';" | sed 's/^/剩余匹配: /'

log "4/7 从备份恢复"
sudo bash -c "zcat '$BK' | mysql"
log "导入完成"

log "5/7 校验数据"
sudo mysql -N -e "SELECT CONCAT('tools=',COUNT(*)) FROM bioinfo_db.bio_tool; SELECT CONCAT('cats=',COUNT(*)) FROM bioinfo_db.bio_category; SELECT CONCAT('users=',COUNT(*)) FROM bioinfo_db.sys_user;"
sudo mysql -N -e "SELECT CONCAT('示例记录: ', name, ' / ', homepage) FROM bioinfo_db.bio_tool WHERE id=1;"

log "6/7 校验应用账号仍可用（最小权限）"
sudo mysql -N -e "SHOW GRANTS FOR 'bioinfo_app'@'127.0.0.1';" | tail -1

log "7/7 重启应用并验证"
sudo systemctl start tomcat
sleep 22
sudo systemctl is-active tomcat
echo "经 Nginx 访问 /bioinfo/tools -> $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1/bioinfo/tools)"
echo "首页 BWA 出现次数: $(curl -s http://127.0.0.1/bioinfo/tools | grep -c BWA)"
log "演练结束"

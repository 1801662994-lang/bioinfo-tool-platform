#!/bin/bash
# 26 新主机恢复演练：停应用 -> 现场快照 -> 删库 -> 从备份重建 -> 校验 -> 恢复服务
set -u
log(){ echo "[$(date '+%F %T')] $*"; }

log "0/7 演练开始"
date

log "1/7 演练前基线"
mysql -N -e "SELECT CONCAT('tools=',COUNT(*)) FROM bioinfo_db.bio_tool; SELECT CONCAT('cats=',COUNT(*)) FROM bioinfo_db.bio_category; SELECT CONCAT('users=',COUNT(*)) FROM bioinfo_db.sys_user;"

log "2/7 停止应用（模拟故障窗口）"
systemctl stop tomcat
sleep 2
echo -n "tomcat: "; systemctl is-active tomcat || true

log "3/7 现场快照备份"
/opt/bioinfo/backup_db.sh
BK=$(ls -t /var/backups/bioinfo/*.sql.gz | head -1)
log "使用备份文件: $BK"
ls -lh "$BK"
echo "备份内 INSERT 语句数: $(zcat "$BK" | grep -c 'INSERT INTO')"
echo "备份内建库语句数: $(zcat "$BK" | grep -c 'CREATE DATABASE')"

log "4/7 模拟故障：物理删除数据库"
mysql -e "DROP DATABASE IF EXISTS bioinfo_db;"
echo -n "删除后匹配 bioinfo_db 的库: "; mysql -N -e "SHOW DATABASES LIKE 'bioinfo_db';" | wc -l

log "5/7 从备份恢复"
START=$(date +%s)
zcat "$BK" | mysql
END=$(date +%s)
echo "恢复耗时: $((END-START)) 秒"

log "6/7 校验数据完整性与应用账号权限"
mysql -N -e "SELECT CONCAT('tools=',COUNT(*)) FROM bioinfo_db.bio_tool; SELECT CONCAT('cats=',COUNT(*)) FROM bioinfo_db.bio_category; SELECT CONCAT('users=',COUNT(*)) FROM bioinfo_db.sys_user; SELECT CONCAT('id=1 -> ', name, ' | ', homepage) FROM bioinfo_db.bio_tool WHERE id=1;"
mysql -N -e "SHOW GRANTS FOR 'bioinfo_app'@'127.0.0.1';" | tail -1

log "7/7 重启应用并验证可用性"
systemctl start tomcat
sleep 22
echo -n "tomcat: "; systemctl is-active tomcat
echo "http   /bioinfo/tools -> $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1/bioinfo/tools)"
echo "https  /bioinfo/tools -> $(curl -sk -o /dev/null -w '%{http_code}' https://127.0.0.1/bioinfo/tools)"
echo "首页 BWA 出现次数: $(curl -sk https://127.0.0.1/bioinfo/tools | grep -c BWA)"
log "演练结束"

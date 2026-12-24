#!/bin/bash
# 20 新主机数据库初始化：root 口令、导入全库备份、应用账号、端口与监听加固
set -u
log(){ echo "[$(date '+%F %T')] $*"; }

log "1/6 设置 root 强口令（32 位随机）"
DB_ROOT_PWD=$(openssl rand -hex 16)
mysql -u root <<SQL
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PWD}';
FLUSH PRIVILEGES;
SQL
printf '[client]\nuser=root\npassword=%s\n' "$DB_ROOT_PWD" > /root/.my.cnf
chmod 600 /root/.my.cnf
mysql -N -e "SELECT 'root 免密登录已关闭，改 .my.cnf' AS s;"

log "2/6 导入全库备份（自包含，含 CREATE DATABASE）"
zcat /tmp/bioinfo_db_final.sql.gz | mysql
mysql -N -e "SELECT CONCAT('tools=',COUNT(*)) FROM bioinfo_db.bio_tool; SELECT CONCAT('cats=',COUNT(*)) FROM bioinfo_db.bio_category; SELECT CONCAT('users=',COUNT(*)) FROM bioinfo_db.sys_user;"

log "3/6 建应用账号（仅本机、最小权限）"
APP_PWD=$(openssl rand -hex 16)
mysql <<SQL
DROP USER IF EXISTS 'bioinfo_app'@'127.0.0.1';
CREATE USER 'bioinfo_app'@'127.0.0.1' IDENTIFIED BY '${APP_PWD}';
GRANT SELECT, INSERT, UPDATE, DELETE ON bioinfo_db.* TO 'bioinfo_app'@'127.0.0.1';
FLUSH PRIVILEGES;
SQL
mysql -N -e "SHOW GRANTS FOR 'bioinfo_app'@'127.0.0.1';" | tail -1

log "4/6 写应用连接配置（600，仅 root 可读）"
mkdir -p /opt/bioinfo
chmod 700 /opt/bioinfo
cat > /opt/bioinfo/db.env <<ENV
DB_URL=jdbc:mysql://127.0.0.1:3307/bioinfo_db?useUnicode=true&characterEncoding=utf8&useSSL=false&serverTimezone=Asia/Shanghai&allowPublicKeyRetrieval=true
DB_USER=bioinfo_app
DB_PASSWORD=${APP_PWD}
ENV
chmod 600 /opt/bioinfo/db.env
ls -l /opt/bioinfo/db.env

log "5/6 数据库加固：改端口 3307、只监听 127.0.0.1、关闭 X Plugin"
cat > /etc/my.cnf.d/bioinfo.cnf <<'CNF'
[mysqld]
port = 3307
bind-address = 127.0.0.1
mysqlx = 0
character-set-server = utf8mb4
collation-server = utf8mb4_general_ci
skip-name-resolve
CNF
systemctl restart mysqld
sleep 6
echo -n "mysqld 状态: "; systemctl is-active mysqld
echo "监听面:"; ss -lntp | grep -E ':330[0-9]' || echo "  无 3306/3307 对外监听异常"

log "6/6 以应用账号连 3307 验证"
mysql -h 127.0.0.1 -P 3307 -u bioinfo_app -p"${APP_PWD}" -e "USE bioinfo_db; SELECT COUNT(*) AS tools FROM bio_tool;" 2>&1 | tail -3

echo "===== 完成，应用口令如下（同时已写入 /opt/bioinfo/db.env）====="
echo "APP_PWD=${APP_PWD}"

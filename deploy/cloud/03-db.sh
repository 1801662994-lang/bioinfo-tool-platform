#!/bin/bash
# 03 数据库：限制监听、导入结构与数据、建立最小权限应用账号
set -u

echo "===== 收紧 mysqld 配置 ====="
sudo tee /etc/my.cnf.d/bioinfo.cnf >/dev/null <<'CNF'
[mysqld]
bind-address=127.0.0.1
character-set-server=utf8mb4
collation-server=utf8mb4_general_ci
innodb_buffer_pool_size=128M
max_connections=80
CNF
sudo systemctl restart mysqld
sleep 4
sudo ss -lntp | grep 3306 || echo "3306 未监听"

echo "===== 导入结构与数据 ====="
sudo mysql < /tmp/schema.sql    && echo "schema OK"
sudo mysql < /tmp/seed_data.sql && echo "seed_data OK"
sudo mysql < /tmp/seed_admin.sql && echo "seed_admin OK"

echo "===== 设置 root 强口令（写入 /root/.my.cnf，600）====="
ROOT_PWD=$(openssl rand -hex 16)
sudo mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED BY '${ROOT_PWD}';"
printf '[client]\nuser=root\npassword=%s\n' "$ROOT_PWD" | sudo tee /root/.my.cnf >/dev/null
sudo chmod 600 /root/.my.cnf

echo "===== 建立应用专用账号（仅本机、仅增删改查）====="
APP_PWD=$(openssl rand -hex 16)
sudo mysql -e "CREATE USER IF NOT EXISTS 'bioinfo_app'@'127.0.0.1' IDENTIFIED BY '${APP_PWD}'; GRANT SELECT,INSERT,UPDATE,DELETE ON bioinfo_db.* TO 'bioinfo_app'@'127.0.0.1'; FLUSH PRIVILEGES;"
sudo mkdir -p /opt/bioinfo
printf 'DB_USER=bioinfo_app\nDB_PWD=%s\nDB_URL=jdbc:mysql://127.0.0.1:3306/bioinfo_db?useUnicode=true&characterEncoding=utf8&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Shanghai\n' "$APP_PWD" | sudo tee /opt/bioinfo/db.env >/dev/null
sudo chmod 600 /opt/bioinfo/db.env

echo "===== 校验 ====="
sudo mysql -N -e "SELECT CONCAT('bio_category=',COUNT(*)) FROM bioinfo_db.bio_category; SELECT CONCAT('bio_tool=',COUNT(*)) FROM bioinfo_db.bio_tool; SELECT CONCAT('sys_user=',COUNT(*)) FROM bioinfo_db.sys_user;" 2>/dev/null
sudo mysql -e "SHOW GRANTS FOR 'bioinfo_app'@'127.0.0.1';" 2>/dev/null
sudo mysql -N -e "SELECT username, role FROM bioinfo_db.sys_user;" 2>/dev/null
echo "APP_PWD=${APP_PWD}"

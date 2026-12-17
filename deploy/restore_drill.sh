#!/bin/bash
# ============================================================
# 数据库恢复演练脚本（对应任务书“备份与恢复演练”得分点）
# 用法：sudo DB_PASS='口令' ./restore_drill.sh /data/backup/mysql/bioinfo_db_20261218_031000.sql.gz
# 流程：停应用 → 备份当前库 → 删库重造 → 导入备份 → 校验数据 → 重新启动
# ============================================================
set -euo pipefail

BACKUP_FILE="${1:?用法: restore_drill.sh <备份文件.sql.gz>}"
DB_NAME="bioinfo_db"
DB_USER="root"
DB_PASS="${DB_PASS:?请通过环境变量 DB_PASS 传入数据库口令}"
APP_SERVICE="tomcat"

echo "[1/6] 停止应用 $APP_SERVICE"
systemctl stop "$APP_SERVICE" || true

echo "[2/6] 保存现场（恢复前的现状快照，便于回滚）"
SAFE="/data/backup/mysql/${DB_NAME}_beforerestore_$(date +%Y%m%d_%H%M%S).sql.gz"
mysqldump -u"$DB_USER" -p"$DB_PASS" --single-transaction "$DB_NAME" | gzip > "$SAFE"
echo "      现场快照：$SAFE"

echo "[3/6] 模拟数据库损坏：删除并重建库"
mysql -u"$DB_USER" -p"$DB_PASS" -e "DROP DATABASE IF EXISTS ${DB_NAME}; CREATE DATABASE ${DB_NAME} DEFAULT CHARACTER SET utf8mb4;"

echo "[4/6] 从备份恢复"
gunzip -c "$BACKUP_FILE" | mysql -u"$DB_USER" -p"$DB_PASS" --default-character-set=utf8mb4 "$DB_NAME"

echo "[5/6] 校验数据完整性"
mysql -u"$DB_USER" -p"$DB_PASS" -e "
USE ${DB_NAME};
SELECT '分类数' AS 指标, COUNT(*) AS 数量 FROM bio_category
UNION ALL SELECT '工具数', COUNT(*) FROM bio_tool
UNION ALL SELECT '用户数', COUNT(*) FROM sys_user
UNION ALL SELECT '收藏数', COUNT(*) FROM user_favorite;"

echo "[6/6] 重新启动应用"
systemctl start "$APP_SERVICE"
sleep 5
curl -k -s -o /dev/null -w "      首页 HTTP 状态码：%{http_code}\n" https://127.0.0.1/tools || true

echo "恢复演练完成，请截图保存以上输出作为报告证据。"
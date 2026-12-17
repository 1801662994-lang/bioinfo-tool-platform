#!/bin/bash
# ============================================================
# MySQL 每日全量备份脚本
# 依赖：mysqldump（MySQL 自带）；可选 ossutil（备份异地保存到 OSS）
# 部署：cp 到 /opt/scripts/backup_mysql.sh && chmod +x
# 定时：crontab -e 追加  10 3 * * * DB_PASS='真实口令' /opt/scripts/backup_mysql.sh
# ============================================================
set -euo pipefail

DB_HOST="127.0.0.1"
DB_PORT="3306"
DB_NAME="bioinfo_db"
DB_USER="bioinfo_app"                       # 只授予该库权限的最小权限账号
DB_PASS="${DB_PASS:?请通过环境变量 DB_PASS 传入数据库口令}"

BACKUP_DIR="/data/backup/mysql"
LOG_FILE="/var/log/bioinfo_backup.log"
KEEP_DAYS=14
STAMP="$(date +%Y%m%d_%H%M%S)"
FILE="${BACKUP_DIR}/${DB_NAME}_${STAMP}.sql.gz"

mkdir -p "$BACKUP_DIR"

# --single-transaction：InnoDB 一致性快照，不锁表
mysqldump -h"$DB_HOST" -P"$DB_PORT" -u"$DB_USER" -p"$DB_PASS" \
  --single-transaction --routines --triggers --events \
  --default-character-set=utf8mb4 "$DB_NAME" | gzip > "$FILE"

# 校验备份文件非空，避免产生 0 字节“假备份”
if [ ! -s "$FILE" ]; then
  echo "[$(date '+%F %T')] ERROR 备份文件为空：$FILE" | tee -a "$LOG_FILE"
  exit 1
fi

# 保留最近 KEEP_DAYS 天
find "$BACKUP_DIR" -name "${DB_NAME}_*.sql.gz" -mtime +${KEEP_DAYS} -delete

# 异地保存（可选）
if command -v ossutil >/dev/null 2>&1; then
  ossutil cp "$FILE" oss://bioinfo-backup/mysql/ -f >/dev/null
fi

echo "[$(date '+%F %T')] OK $(du -h "$FILE" | cut -f1) $FILE" >> "$LOG_FILE"
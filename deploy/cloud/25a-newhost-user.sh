#!/bin/bash
# 25a 建立运维账号 ecs-user（密钥 + 免密 sudo），此步不修改 sshd，避免锁死
set -u
log(){ echo "[$(date '+%F %T')] $*"; }
PUB='ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOmhrlAD4eKAFEkmxaJbEuAcekHictZHPlVquR42F8gl bioinfo-ecs'

log "1/4 创建 ecs-user"
if id ecs-user >/dev/null 2>&1; then
  echo "已存在，跳过创建"
else
  useradd -m -s /bin/bash ecs-user
fi
usermod -aG wheel ecs-user 2>/dev/null || true
id ecs-user

log "2/4 免密 sudo（仅该账号）"
echo 'ecs-user ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/ecs-user
chmod 440 /etc/sudoers.d/ecs-user
visudo -c 2>&1 | tail -2

log "3/4 写入公钥"
install -d -m 700 -o ecs-user -g ecs-user /home/ecs-user/.ssh
touch /home/ecs-user/.ssh/authorized_keys
grep -qF "$PUB" /home/ecs-user/.ssh/authorized_keys || echo "$PUB" >> /home/ecs-user/.ssh/authorized_keys
chown ecs-user:ecs-user /home/ecs-user/.ssh/authorized_keys
chmod 600 /home/ecs-user/.ssh/authorized_keys
ls -ld /home/ecs-user/.ssh /home/ecs-user/.ssh/authorized_keys
echo "authorized_keys 行数: $(wc -l < /home/ecs-user/.ssh/authorized_keys)"

log "4/4 当前 sshd 关键配置（尚未改动）"
grep -E '^(PasswordAuthentication|PermitRootLogin|PubkeyAuthentication|AllowUsers)' /etc/ssh/sshd_config
echo "===== 完成，等待外部验证 ecs-user 登录 ====="

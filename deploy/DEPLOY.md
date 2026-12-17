# 阿里云 ECS 部署手册（BioTools 生物信息学工具资源管理平台）

> 目标环境：Alibaba Cloud Linux 3.2104 LTS 64 位 / 2 核 2G / 弹性公网 EIP
> 组件：JDK 17 + Tomcat 11 + MySQL 8 + Nginx（HTTPS 反向代理）
> 公网只开放 22 / 80 / 443，8080 与 3306 一律不对公网开放。

---

## 0. 云资源与网络规划

| 资源 | 建议配置 | 说明 |
| --- | --- | --- |
| VPC | 10.0.0.0/16 | 新建专有网络 |
| 交换机 | 10.0.1.0/24 | 与 ECS 同可用区 |
| ECS | ecs.t6-c1m2.small（1核2G）或 2核2G | Alibaba Cloud Linux 3.2104 LTS |
| 弹性公网 IP | 按使用流量计费 | 绑定到 ECS |
| 安全组 | 见下表 | 最小权限 |

安全组入方向规则（其余全部拒绝）：

| 端口 | 协议 | 授权对象 | 用途 |
| --- | --- | --- | --- |
| 22 | TCP | 你的本机公网 IP/32 | SSH 运维 |
| 80 | TCP | 0.0.0.0/0 | HTTP，仅用于跳转 HTTPS |
| 443 | TCP | 0.0.0.0/0 | HTTPS 业务访问 |

> 截图要求：安全组规则列表页 + 网络拓扑（VPC→交换机→ECS→EIP），用于报告「网络架构图」章节。

---

## 1. 系统初始化与 SSH 密钥登录

```bash
# 1) 创建运维账号，禁用 root 直接密码登录
useradd -m -G wheel deploy && passwd deploy

# 2) 上传本机公钥
mkdir -p /home/deploy/.ssh
vi /home/deploy/.ssh/authorized_keys      # 粘贴本机 ~/.ssh/id_ed25519.pub 内容
chmod 700 /home/deploy/.ssh && chmod 600 /home/deploy/.ssh/authorized_keys
chown -R deploy:deploy /home/deploy/.ssh

# 3) 关闭口令登录（改完先别退出，另开一个窗口验证能登录）
sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
systemctl restart sshd

# 4) 主机防火墙
systemctl enable --now firewalld
firewall-cmd --permanent --add-service=ssh
firewall-cmd --permanent --add-service=http
firewall-cmd --permanent --add-service=https
firewall-cmd --reload
```

---

## 2. 安装运行环境

```bash
# JDK 17
dnf install -y java-17-openjdk java-17-openjdk-devel
java -version

# MySQL 8
dnf install -y mysql-server
systemctl enable --now mysqld
mysql_secure_installation            # 设置强口令、删除匿名用户、禁止 root 远程

# Nginx
dnf install -y nginx
systemctl enable --now nginx

# Tomcat 11（官方二进制包）
cd /opt
curl -LO https://dlcdn.apache.org/tomcat/tomcat-11/v11.0.25/bin/apache-tomcat-11.0.25.tar.gz
tar -xzf apache-tomcat-11.0.25.tar.gz && mv apache-tomcat-11.0.25 tomcat
useradd -r -s /sbin/nologin tomcat
chown -R tomcat:tomcat /opt/tomcat
```

Tomcat 只监听本机回环地址（关键安全项）：

```bash
sed -i 's/port="8080" protocol="HTTP\/1.1"/port="8080" protocol="HTTP\/1.1" address="127.0.0.1"/' /opt/tomcat/conf/server.xml
grep -n 'Connector port' /opt/tomcat/conf/server.xml
```

systemd 托管：

```bash
cat > /etc/systemd/system/tomcat.service <<'EOF'
[Unit]
Description=Apache Tomcat 11 (BioTools)
After=network.target mysqld.service

[Service]
Type=forking
User=tomcat
Group=tomcat
Environment="JAVA_HOME=/usr/lib/jvm/jre-17-openjdk"
Environment="CATALINA_HOME=/opt/tomcat"
Environment="CATALINA_PID=/opt/tomcat/temp/tomcat.pid"
Environment="DB_URL=jdbc:mysql://127.0.0.1:3306/bioinfo_db?useUnicode=true&characterEncoding=utf8&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=Asia/Shanghai"
Environment="DB_USER=bioinfo_app"
Environment="DB_PASSWORD=换成强口令"
ExecStart=/opt/tomcat/bin/startup.sh
ExecStop=/opt/tomcat/bin/shutdown.sh
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload && systemctl enable --now tomcat
```

> 数据库账号密码通过环境变量注入，服务器上不出现明文配置文件；应用侧 DBUtil 优先读取环境变量。

---

## 3. 初始化数据库（最小权限）

```bash
mysql -uroot -p <<'SQL'
CREATE DATABASE bioinfo_db DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE USER 'bioinfo_app'@'127.0.0.1' IDENTIFIED BY '换成强口令';
GRANT SELECT, INSERT, UPDATE, DELETE ON bioinfo_db.* TO 'bioinfo_app'@'127.0.0.1';
-- 备份脚本需要读取权限
GRANT SELECT, LOCK TABLES, SHOW VIEW, EVENT, TRIGGER ON bioinfo_db.* TO 'bioinfo_app'@'127.0.0.1';
FLUSH PRIVILEGES;
SQL

# 导入结构与数据（把仓库里的 db/*.sql 上传到 /tmp）
mysql -uroot -p --default-character-set=utf8mb4 bioinfo_db < /tmp/schema.sql
mysql -uroot -p --default-character-set=utf8mb4 bioinfo_db < /tmp/seed_data.sql
mysql -uroot -p --default-character-set=utf8mb4 bioinfo_db < /tmp/seed_admin.sql
```

> 注意：schema.sql 内的 `USE bioinfo_db;` 与 `CREATE DATABASE` 重复执行无害；导入时指定库名即可。

---

## 4. 部署应用

```bash
# 本地打包
./build.ps1 -War                     # Windows
# 或在 Linux 上用 javac + jar 手工打包，产物 dist/bioinfo.war

# 上传并部署
scp dist/bioinfo.war deploy@<EIP>:/tmp/
sudo mv /tmp/bioinfo.war /opt/tomcat/webapps/
sudo chown tomcat:tomcat /opt/tomcat/webapps/bioinfo.war
sudo systemctl restart tomcat

# 本机自测（Tomcat 只监听 127.0.0.1）
curl -I http://127.0.0.1:8080/bioinfo/tools
```

---

## 5. Nginx + HTTPS + 域名解析

1. 在阿里云「数字证书管理服务」申请免费 DV 证书，下载 Nginx 格式（`.pem` + `.key`）。
2. 上传证书：

```bash
mkdir -p /etc/nginx/cert
scp bioinfo.example.com.pem bioinfo.example.com.key deploy@<EIP>:/tmp/
sudo mv /tmp/bioinfo.example.com.* /etc/nginx/cert/
sudo chmod 600 /etc/nginx/cert/*
```

3. 配置站点（本仓库 `deploy/nginx-bioinfo.conf`，注意替换 server_name 与证书文件名）：

```bash
sudo cp deploy/nginx-bioinfo.conf /etc/nginx/conf.d/bioinfo.conf
sudo sed -i 's/bioinfo.example.com/你的域名/g' /etc/nginx/conf.d/bioinfo.conf
sudo nginx -t && sudo systemctl reload nginx
```

4. 域名解析：在域名控制台添加 A 记录 `@ → EIP`、`www → EIP`，TTL 600。
5. 验证（截图留证）：

```bash
nslookup 你的域名
dig 你的域名 +short
curl -I http://你的域名            # 期望 301 到 https
curl -I https://你的域名/tools     # 期望 200
openssl s_client -connect 你的域名:443 -servername 你的域名 </dev/null 2>/dev/null | openssl x509 -noout -dates -subject
```

> 未完成 ICP 备案的域名无法在境内 ECS 上通过 80/443 正常访问，报告中需说明现状与替代方案（如仅用 EIP 访问、或使用境外节点实验）。

---

## 6. 日志

```bash
# 应用业务日志：由 java.util.logging 写入 Tomcat 日志，操作记录同时入库 op_log 表
sudo cp deploy/logrotate-bioinfo.conf /etc/logrotate.d/bioinfo
sudo logrotate -d /etc/logrotate.d/bioinfo     # 语法与策略检查
sudo logrotate -f /etc/logrotate.d/bioinfo     # 强制执行一次，便于截图

# 查看证据
tail -n 20 /var/log/nginx/bioinfo_access.log
mysql -uroot -p -e "select * from bioinfo_db.op_log order by id desc limit 10;"
ls -lh /opt/tomcat/logs/
```

---

## 7. 每日备份与恢复演练

```bash
mkdir -p /opt/scripts /data/backup/mysql
sudo cp deploy/backup_mysql.sh /opt/scripts/ && sudo chmod +x /opt/scripts/backup_mysql.sh
sudo cp deploy/restore_drill.sh /opt/scripts/ && sudo chmod +x /opt/scripts/restore_drill.sh

# 手动跑一次，确认能产出非空备份
sudo DB_PASS='bioinfo_app 的口令' /opt/scripts/backup_mysql.sh
ls -lh /data/backup/mysql/

# 定时任务：每天 03:10
(sudo crontab -l 2>/dev/null; echo "10 3 * * * DB_PASS='口令' /opt/scripts/backup_mysql.sh") | sudo crontab -
sudo crontab -l

# 恢复演练（务必截图：命令输出 + 恢复后页面正常）
sudo DB_PASS='root口令' /opt/scripts/restore_drill.sh /data/backup/mysql/bioinfo_db_XXXXXXXX_XXXXXX.sql.gz
```

> 异地保存：安装 ossutil 并配置 AK 后，脚本会自动把备份同步到 `oss://bioinfo-backup/mysql/`。

---

## 8. 上线验收清单

- [ ] 安全组只有 22/80/443，8080、3306 未对公网开放（`nmap` 或云控制台截图）
- [ ] SSH 已禁止口令登录（`ssh -o PreferredAuthentications=password root@EIP` 应失败）
- [ ] 数据库应用账号为最小权限，root 不允许远程
- [ ] `http://域名` 301 跳 `https://域名`，证书有效
- [ ] 全部功能可用：分类浏览、检索、注册登录、收藏、后台增删改
- [ ] Nginx 访问日志、Tomcat 日志、op_log 表均有数据
- [ ] 备份文件存在且非空，已做过一次完整恢复演练
- [ ] 实验结束后释放 ECS/EIP，避免继续计费
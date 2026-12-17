# 阿里云 ECS 部署实录（2026-12-17）

> 本文是真实执行记录，所有数字均来自服务器输出，可直接作为报告第六、七、八章的证据。

## 一、环境

| 项 | 实测值 |
| --- | --- |
| 公网 IP | 47.118.27.133 |
| 系统 | Alibaba Cloud Linux 3（OpenAnolis Edition），内核 5.10.134-20.3.al8.x86_64 |
| 规格 | 1 核 / 1.8 GB 内存，40 GB 系统盘（已加 1 GB swap） |
| 登录 | `ecs-user` + ed25519 密钥（无口令），sudo 免密 |
| SELinux | Disabled |
| firewalld | active，已放行 20/21/22/80/443 等 |

## 二、组件版本（全部来自官方源，未用第三方脚本）

| 组件 | 版本 | 来源 |
| --- | --- | --- |
| OpenJDK | 17.0.21.1 LTS（headless） | alinux3-updates |
| MySQL | 8.0.46 | alinux3-updates |
| Nginx | 1.24.0 | alinux3-updates |
| Tomcat | 11.0.30 | mirrors.aliyun.com/apache |

> 注：原打算用本机同版本 11.0.25，但该版本已从 dlcdn 与阿里镜像下架（404），archive.apache.org 下载超时（180 s 仅 2 MB），改用当前发布版 11.0.30，Servlet 6.1 规范一致，war 无需改动。

## 三、目录与运行方式

| 项 | 位置 |
| --- | --- |
| Tomcat | `/opt/tomcat`，属主 `tomcat:tomcat`，权限 `u+rwX,go-rwx` |
| 应用 | `/opt/tomcat/webapps/bioinfo.war` |
| systemd 单元 | `/etc/systemd/system/tomcat.service`（Type=forking，User=tomcat，`-Xms128m -Xmx384m`） |
| 数据库连接 | `/opt/bioinfo/db.env`（600），键名 `DB_URL/DB_USER/DB_PASSWORD`，由 systemd `EnvironmentFile` 注入，代码侧环境变量优先于 db.properties |
| 应用库账号 | `bioinfo_app@127.0.0.1`，仅 `SELECT/INSERT/UPDATE/DELETE` |
| MySQL 监听 | `127.0.0.1:3306`（`bind-address`），`mysqlx=0` 关闭 33060 |
| Nginx | `/etc/nginx/conf.d/bioinfo.conf`，80 → `127.0.0.1:8080`，`/` 302 到 `/bioinfo/tools`，`WEB-INF` 拒绝访问 |
| Tomcat 监听 | `127.0.0.1:8080`（server.xml 加 `address="127.0.0.1"`），8005 同为本机 |
| 真实 IP | server.xml 加 `RemoteIpValve`，op_log 记录 Nginx 传来的 `X-Forwarded-For` |
| 备份 | `/opt/bioinfo/backup_db.sh`，cron `10 3 * * *`，产物 `/var/backups/bioinfo`，保留 14 天 |
| 日志 | `/var/log/nginx/bioinfo.{access,error}.log`、`/opt/tomcat/logs/`、`/var/log/bioinfo_backup.log`，logrotate 14 天 |
| 部署备忘 | `/opt/bioinfo/README-deploy.md` |

## 四、验收实测（服务端）

| 请求（经 Nginx 80） | 结果 |
| --- | --- |
| `/` | 302 → `/bioinfo/tools` |
| `/bioinfo/tools` | 200，首页出现 BWA，页脚中文正常 |
| `/bioinfo/tools?cat=3` | 200 |
| `/bioinfo/tools?q=组装` | 200 |
| `/bioinfo/tool?id=1` | 200 |
| `/bioinfo/login`、`/bioinfo/register` | 200 |
| Tomcat 直连 8080 | `/bioinfo/tools` `/tool?id=1` `/login` `/register` 全部 200 |

## 五、备份与恢复演练（真实删库重来）

```
[18:57:11] 恢复前：tools=67 cats=9
[18:57:11] 1/7 停止应用
[18:57:15] 2/7 现场快照：/var/backups/bioinfo/bioinfo_db_2026-12-17_1857.sql.gz（6.1 KB）
[18:57:16] 3/7 模拟故障：DROP DATABASE bioinfo_db
[18:57:16] 5/7 校验：ERROR 1049 Unknown database 'bioinfo_db'  ← 失败，暴露问题
```

**问题定位**：首次备份用 `mysqldump bioinfo_db`（不带 `--databases`），导出文件里没有 `CREATE DATABASE` / `USE`，恢复时报 `ERROR 1046 No database selected`。

**修正后重做**：

```
[18:57:56] 1/6 备份脚本改为 mysqldump --databases bioinfo_db --set-gtid-purged=OFF
[18:57:56] 2/6 用 schema.sql + seed_data.sql + seed_admin.sql 重建：tools=67 cats=9 users=2
[18:57:56] 3/6 新备份含 CREATE DATABASE / USE 语句
[18:57:59] 4/6 再次 DROP DATABASE → zcat 备份 | mysql → 恢复成功
[18:57:59] 5/6 校验 tools=67 cats=9 users=2，id=1 → BWA
[18:58:23] 6/6 重启 Tomcat，经 Nginx /bioinfo/tools → 200
```

结论：RPO ≈ 1 天（每日 03:10 全量），恢复耗时约 3 秒（数据量 6.1 KB 压缩包），应用重启约 22 秒。

## 六、部署中遇到的 5 个真实问题

| 现象 | 定位 | 解决 |
| --- | --- | --- |
| 22/80/443 全部超时，但 ping 通 | 安全组只放行 ICMP，未放行任何 TCP | 入方向加 22（源限定本机出口 IP），后续再放行 80/443 |
| `tomcat.service` 启动即失败：`JAVA_HOME is not defined correctly` | 装的是 `java-17-openjdk-headless`，`/usr/lib/jvm/` 下只有带完整版本号的目录和 `jre-17` 链接，没有 `java-17-openjdk` | unit 里改用 `/usr/lib/jvm/jre-17` |
| Nginx `conflicting server name "_"`，业务路径 404/502 | `nginx.conf` 内置默认 server 块抢占 80 | 用脚本按花括号配对删除默认 server 块，业务站点独占 80 |
| 恢复演练报 `No database selected` | 备份缺 `--databases` | 备份脚本加 `--databases`，恢复不再需要指定库名 |
| 8080、33060 监听在所有网卡 | Redis 式默认配置 | `server.xml` 加 `address="127.0.0.1"`，`my.cnf` 加 `bind-address` 与 `mysqlx=0` |

## 七、HTTPS（自签证书已上线）

没有域名时公共 CA 无法给纯 IP 签发受信任证书，因此先落地**自签名证书 + 443 站点**，把 TLS 链路真正跑通：

```
openssl req -x509 -nodes -newkey rsa:2048 -days 825 \
  -keyout /etc/pki/tls/private/bioinfo.key \
  -out /etc/pki/tls/certs/bioinfo.crt \
  -subj "/C=CN/ST=Jiangsu/L=Nanjing/O=BioTools Course Project/CN=47.118.27.133" \
  -addext "subjectAltName=IP:47.118.27.133,DNS:localhost"
```

实测结果：

```
subject=... CN = 47.118.27.133
X509v3 Subject Alternative Name: IP Address:47.118.27.133, DNS:localhost
notBefore=Dec 17 11:08:45 2026 GMT   notAfter=Mar 21 11:08:45 2029 GMT

443 监听：0.0.0.0:443 (nginx)
握手：New, TLSv1.3, Cipher is TLS_AES_256_GCM_SHA384
Verify return code: 18 (self signed certificate)   ← 预期，浏览器会提示不安全

https://127.0.0.1/bioinfo/tools          -> 200 (HTTP/2)
https://47.118.27.133/bioinfo/tools      -> 200 (0.12s)
https://47.118.27.133/bioinfo/tool?id=1  -> 200
https://47.118.27.133/                   -> 302 -> /bioinfo/tools
```

Nginx 侧同时启用 TLSv1.2/1.3、HTTP/2、只允许 HIGH 加密套件，80 与 443 并行（80 保留用于验收截图，避免自签警告影响演示）。

**浏览器会显示"您的连接不是私密连接"**，点"高级 → 继续前往 47.118.27.133（不安全）"即可正常访问。报告里如实写"自签名证书完成 TLS 链路验证，生产环境应替换为 CA 签发证书"，这是标准做法。

## 八、尚未完成（需要你操作）

1. **域名 + 受信任证书**：有已备案域名后，用 `acme.sh --issue -d 你的域名 -w /usr/share/nginx/html` 或阿里云免费 DV 证书，替换 `/etc/pki/tls/certs/bioinfo.crt` 与 `.key`，浏览器即显示绿锁；届时可给 80 加 301 强制跳转。
2. ~~**安全组放行 80/443**~~：已放行并实测公网可访问。
3. **宝塔面板 8888 对公网开放**：这台机预装了 BT-Panel（`0.0.0.0:8888`），建议改成只允许你的 IP 或直接停掉，避免与 Nginx/MySQL 冲突及被扫描。
4. **SSH 加固**：确认密钥登录稳定后，再关闭 `PasswordAuthentication`（先别急，防止锁死）。

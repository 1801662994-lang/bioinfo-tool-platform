# 安全加固清单（对照任务书「安全防护」评分项逐条自查）

| # | 加固项 | 具体做法 | 验证方式 | 已完成 |
| --- | --- | --- | --- | --- |
| 1 | 安全组最小权限 | 只放行 22（限本机 IP）、80、443；8080、3306 不对公网开放 | 云控制台规则截图；`nmap -Pn <EIP>` 只看到 22/80/443 | ☐ |
| 2 | SSH 密钥登录 | `PasswordAuthentication no`、`PermitRootLogin no`，运维走普通账号 + wheel 组 | `ssh -o PreferredAuthentications=password root@EIP` 失败截图 | ☐ |
| 3 | 主机防火墙 | firewalld 仅放行 ssh/http/https | `firewall-cmd --list-all` | ☐ |
| 4 | 应用端口不暴露 | Tomcat Connector 绑定 `address="127.0.0.1"`，只经 Nginx 反代 | `ss -lntp \| grep 8080` 显示 127.0.0.1 | ☐ |
| 5 | 数据库账号最小权限 | 应用用 `bioinfo_app`，仅本库 SELECT/INSERT/UPDATE/DELETE；root 禁远程 | `SHOW GRANTS FOR 'bioinfo_app'@'127.0.0.1';` | ☐ |
| 6 | 数据库改默认端口 | `my.cnf` 中 `port=3307`，同步修改连接串 | `ss -lntp \| grep 3307` | ☐ |
| 7 | 口令加盐哈希 | 使用 PBKDF2-HMAC-SHA256，12 万次迭代，每用户独立随机盐，库中仅存 `pbkdf2$...` | `select username, left(password,30) from sys_user;` 看不到明文 | ☐ |
| 8 | 防 SQL 注入 | DAO 层全部 `PreparedStatement` 参数化，动态条件用 `?` 占位符拼接 | 检索框输入 `' OR 1=1 --`，返回空结果且无报错 | ☐ |
| 9 | 防 XSS | 页面输出统一 `Html.esc()` 转义 | 工具描述填写 `<script>alert(1)</script>`，页面原样展示文本 | ☐ |
| 10 | 后台越权防护 | `AdminFilter` 拦截 `/admin/*`，非管理员返回 403 | 普通用户 demo 访问 `/admin/tools` 得到 403 | ☐ |
| 11 | 会话安全 | `web.xml` 配置 httpOnly Cookie、30 分钟超时 | 浏览器开发者工具查看 `JSESSIONID` 带 HttpOnly | ☐ |
| 12 | 安全响应头 | Nginx 与过滤器同时下发 `X-Content-Type-Options`、`X-Frame-Options`、HSTS | `curl -I https://域名/tools` | ☐ |
| 13 | 私有目录保护 | Nginx 对 `/WEB-INF/` 直接 `deny all` | `curl -I https://域名/WEB-INF/web.xml` 返回 404/403 | ☐ |
| 14 | 配置不入库 | `.gitignore` 排除 `WEB-INF/classes/*`；线上用环境变量注入口令 | `git ls-files \| findstr db.properties` 无结果 | ☐ |
| 15 | 操作审计 | 登录、收藏、后台增删改写 `op_log`，含账号/IP/时间 | `select * from op_log order by id desc limit 10;` | ☐ |
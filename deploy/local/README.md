# 本地一键部署

把项目从「刚 clone 下来」变成「浏览器里能点」，一条命令完成，不需要手工建库、不需要手抄 JDBC 配置。

## 前置条件

| 组件 | 版本 | 说明 |
| --- | --- | --- |
| JDK | 17 | 只要装了就行，不要求配 PATH，脚本会自己找 |
| Tomcat | 10.1 / 11 | 必须是 Jakarta EE 版本（`lib/servlet-api.jar` 存在） |
| MySQL | 8.0 及以上 | 服务已启动，知道 root 口令，默认按 `root / 123456` 试 |

## 三种用法

**① 双击运行（推荐给老师看演示）**

双击 `oneclick-deploy.bat`。若 Tomcat 装成了 Windows 服务，建议右键「以管理员身份运行」，否则脚本会退回用 `startup.bat` 启动，同样能跑通。

**② 命令行运行**

```powershell
.\deploy\local\oneclick-deploy.ps1
```

**③ 换一台机器、参数不同**

```powershell
.\deploy\local\oneclick-deploy.ps1 `
    -DbPassword "你的MySQL口令" `
    -TomcatHome "D:\apache-tomcat-11.0.30" `
    -JavaHome "D:\jdk-17"
```

## 参数

| 参数 | 默认值 | 作用 |
| --- | --- | --- |
| `-JavaHome` | 自动探测 | JDK 目录，用于补全 `JAVA_HOME` 和 PATH |
| `-TomcatHome` | `%CATALINA_HOME%` 或常见安装路径 | Tomcat 目录 |
| `-MysqlExe` | PATH 或 `C:\Program Files\MySQL\*\bin\mysql.exe` | mysql 客户端路径 |
| `-DbHost` / `-DbPort` | `127.0.0.1` / `3306` | 数据库地址 |
| `-DbName` | `bioinfo_db` | 库名 |
| `-DbUser` / `-DbPassword` | `root` / `123456` | 连接账号 |
| `-ResetData` | 关 | 先删库再全量重建，回到初始 67 条数据 |
| `-War` | 关 | 打 war 包方式部署；默认是目录部署，热更新更快 |
| `-SkipStart` | 关 | 只部署不启动 |
| `-SkipOpen` | 关 | 不自动打开浏览器 |

## 脚本做了六件事

1. **环境自检**：定位 JDK（`JAVA_HOME` → PATH → 常见安装目录兜底）、Tomcat（校验 `servlet-api.jar`）、mysql 客户端，缺哪个直接说清楚缺哪个
2. **准备数据库**：连一次确认口令有效；库不存在就执行 `schema.sql` + `seed_data.sql` + `seed_admin.sql`；库存在且有数据就跳过并报告条数；加 `-ResetData` 则删库重建
3. **生成连接配置**：把 `jdbc.url / username / password` 写进 `WEB-INF/classes/db.properties`（该文件被 `.gitignore` 排除，明文口令不会进仓库）
4. **编译**：调用项目根的 `build.ps1`，编译 23 个 Java 源文件
5. **部署**：同步到 `webapps\bioinfo`（`-War` 时投放 war）；顺带清掉可能冲突的旧 `bioinfo.war`
6. **启动并等待就绪**：8080 已被占用就认为 Tomcat 在跑；否则依次尝试 Windows 服务、`startup.bat`。随后每 2 秒探测一次，最多 80 秒，返回 200 才算成功，最后打开浏览器

## 常见问题

**`未找到 javac`**
JDK 装了但没进 PATH。脚本已按 `JAVA_HOME` 和 `C:\Program Files\Java\*` 等目录兜底；如果你的 JDK 在别处，用 `-JavaHome` 指定。

**`服务启动被拒（多半是权限）`**
这是正常回退，脚本会改用 `startup.bat` 拉起 Tomcat，不影响结果。想避免这条提示，就用管理员权限运行 bat。

**`应用 40 次探测仍未就绪`**
看 `%CATALINA_HOME%\logs\catalina.*.log`。最常见原因是数据库口令错，日志里会有 `数据库连接失败，请检查 db.properties`。

**8080 被占用**
脚本会跳过启动直接复用已在运行的 Tomcat。要换端口就改 `conf\server.xml` 的 `Connector port`，并把脚本末尾的地址同步改掉。

**想回到初始数据**
```powershell
.\deploy\local\oneclick-deploy.ps1 -ResetData
```

## 与根目录 `deploy-local.ps1` 的区别

| | `deploy-local.ps1`（根目录） | `local\oneclick-deploy.ps1`（本目录） |
| --- | --- | --- |
| 前提 | 数据库已建好、Tomcat 已注册服务 | 只要装了 JDK / Tomcat / MySQL |
| 数据库 | 不处理 | 自动建库、导数据、核对条数 |
| 连接配置 | 需手工复制 `db.properties` | 自动生成 |
| 启动 | 只认 Windows 服务 | 服务失败自动回退 `startup.bat` |
| 验证 | 打印地址，需自己点 | 轮询到 HTTP 200 才报告成功 |
| 适用 | 开发时反复热更新 | 换机器、交作业演示、答辩现场 |

日常改代码用根目录的 `deploy-local.ps1` 更快；换机器或给老师演示用本目录的一键脚本。

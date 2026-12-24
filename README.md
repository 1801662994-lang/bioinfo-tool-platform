# 生物信息学工具资源管理平台（BioTools）

> 《计算机基础综合实践》课程项目。基于 GitHub 开源项目 [awesome-bioinformatics](https://github.com/danielecook/Awesome-Bioinformatics) 二次开发：
> 原项目只是一份 Markdown 工具清单，本项目把它变成 **前端 + 服务端 + 数据库** 的 B/S 管理系统，并完成阿里云 ECS 部署、HTTPS、安全加固、日志与数据库备份恢复、域名解析等网络实践内容。

## 一、功能

| 功能 | 说明 |
| --- | --- |
| 分类浏览 | 按 9 个生信分析流程分类浏览 67 个工具，支持分页 |
| 关键词检索 | 按工具名称、描述模糊检索，可与分类筛选组合 |
| 用户体系 | 注册 / 登录 / 退出，密码 PBKDF2 加盐哈希存储 |
| 工具收藏 | 登录后可收藏 / 取消收藏，查看「我的收藏」 |
| 管理后台 | 管理员新增、编辑、删除工具资源，维护分类 |
| 一键部署到本地 | 详情页为任意工具生成 Conda / Docker / 源码三种安装方案，可复制命令或下载部署包 |
| 热度排序 | 列表支持按最新 / 最多浏览 / 最多收藏 / 最多部署排序，卡片与详情页展示三项计数 |

## 二、技术栈

- 后端：Java 17 + Jakarta Servlet 6.1（Tomcat 11）+ JDBC
- 前端：JSP + Bootstrap 5（无额外前端框架依赖）
- 数据库：MySQL 8+ / 26.x，utf8mb4
- 部署：阿里云 ECS + Nginx 反向代理 + HTTPS（见 `deploy/DEPLOY.md`）

## 三、目录结构

```
bioinfo-tool-platform/
├── src/main/java/com/bioinfo/
│   ├── dao/         # JDBC 数据访问层（全部参数化查询）
│   ├── model/       # 实体与分页对象
│   ├── servlet/     # 控制层
│   ├── filter/      # 编码过滤器、后台权限过滤器
│   └── util/        # 数据库、口令哈希、转义、操作日志工具
├── src/main/webapp/
│   ├── WEB-INF/views/   # JSP 视图（含 admin 子目录）
│   ├── WEB-INF/lib/     # mysql-connector-j 驱动
│   ├── WEB-INF/classes/ # 编译输出 + db.properties（不入库）
│   └── css/             # Bootstrap 与自定义样式
├── db/              # 建表脚本、工具种子数据、初始账号
├── deploy/          # Nginx、备份、日志轮转、上云步骤说明
│   └── local/       # 本地一键部署脚本与说明
├── docs/            # 项目报告骨架
├── build.ps1        # 编译 / 打包
└── deploy-local.ps1 # 本地一键部署到 Tomcat
```

## 四、本地运行

### 一键部署（推荐）

装好 JDK 17 + Tomcat 10/11 + MySQL 8 之后，一条命令跑完全流程：

```powershell
.\deploy\local\oneclick-deploy.ps1
```

也可以双击 `deploy\local\oneclick-deploy.bat`。脚本自动完成：环境自检 → 建库导数据 → 生成 JDBC 配置 → 编译 → 部署 → 启动 → 健康检查 → 打开浏览器，本机实测约 6 秒。参数与排错说明见 [`deploy/local/README.md`](deploy/local/README.md)。

想清空数据回到初始 67 条：

```powershell
.\deploy\local\oneclick-deploy.ps1 -ResetData
```

### 分步手动（了解每一步在做什么时看）

1. 初始化数据库（MySQL 已启动）：

```powershell
mysql --default-character-set=utf8mb4 -uroot -p < db/schema.sql
mysql --default-character-set=utf8mb4 -uroot -p < db/seed_data.sql
mysql --default-character-set=utf8mb4 -uroot -p < db/seed_admin.sql
```

2. 复制配置模板并填写本机数据库账号：

```powershell
Copy-Item src/main/webapp/WEB-INF/classes/db.properties.example src/main/webapp/WEB-INF/classes/db.properties
```

3. 编译并部署到本机 Tomcat：

```powershell
.\deploy-local.ps1
```

4. 浏览器访问 <http://localhost:8080/bioinfo/tools>

## 五、默认账号

| 账号 | 密码 | 角色 |
| --- | --- | --- |
| admin | admin123 | 管理员 |
| demo | demo123 | 普通用户 |

> 口令在库中以 `pbkdf2$迭代次数$salt$hash` 形式存储，登录时校验，不保存明文。

## 六、分支与提交约定

- `dev`：日常开发分支，功能提交都在这里
- `master`：稳定可上线版本，`dev` 自测通过后合并
- 提交信息写清具体改动，例如 `新增工具收藏接口与我的收藏页面`，禁止 `update`、`fix` 这类无意义描述

## 七、开源说明

- 数据来源：awesome-bioinformatics（MIT），本项目仅使用其工具清单作为初始数据，业务系统为自主开发
- 不含任何真实患者数据，全部为公开工具信息
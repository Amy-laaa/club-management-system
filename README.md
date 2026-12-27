# 校园社团综合管理系统 2.0

本版保留 Vue 3、Element Plus、Pinia、Spring Boot 2.7、MyBatis 和 MySQL 8，新增站内消息、社团换届与活动评价，修复报名、权限、场地预约和申请审批等流程。除原有 MyBatis Mapper 外，新增模块使用 Spring JdbcTemplate，共用数据源和事务。

## 从源码构建

Git 仓库提供前后端源码，运行前需要在项目根目录构建一次。建议安装 Node.js 22.12+ 或 24、JDK 17+、Maven 3.8+ 和 MySQL 8.0。在 PowerShell 中依次执行以下命令，每步成功后继续。

```powershell
cd frontend
npm ci
npm run build
cd ../backend
mvn clean package
cd ..
New-Item -ItemType Directory -Force release | Out-Null
Copy-Item backend/target/club-management-1.0.0.jar release/club-management.jar
```

## 快速运行

构建完成后的 `release/club-management.jar` 已包含前端页面。只需 JDK 和 MySQL 8.0，建议使用 JDK 17 或以上。新版默认连接 `localhost:3306` 所在的本机 MySQL，库名为 `club_db_v2`。演示时请让 MySQL 和 Java 使用同一时区，默认按北京时间配置。

1. 把整个压缩包解压到可写目录，在项目根目录打开 PowerShell。若已有旧数据，请先阅读下文的升级步骤。
2. 第一次全新安装，使用有建库权限的 MySQL 账号。演示数据可选，仅对空库执行一次。

```powershell
mysql --default-character-set=utf8mb4 -u root -p
```

进入 MySQL 命令行后执行以下命令。建议使用不含空格的英文解压目录，路径从启动 mysql 的位置计算。

```sql
SOURCE schema.sql;
SOURCE sql/demo-data.sql;
SELECT COUNT(*) FROM club_db_v2.t_activity;
EXIT;
```

3. 在项目根目录的 PowerShell 中启动应用。脚本仅在当前进程中读取数据库密码，无须修改源码。

```powershell
.\start.ps1
```

若系统不允许运行本地脚本，可以直接运行以下命令。

```powershell
$env:DB_USER = 'root'
$env:DB_PASSWORD = (New-Object System.Net.NetworkCredential('', (Read-Host 'MySQL password' -AsSecureString))).Password
java -jar .\release\club-management.jar
```

4. 浏览器打开 [本地社团系统](http://127.0.0.1:8080/)。在首页点击登录，按下表选取账号。在终端按 Ctrl+C 停止服务。

## 演示账号

初始密码都是 `123456`。仅限本地测试。新注册的学生需使用至少 8 位且含字母和数字的密码。

| 学号 | 身份 | 建议演示 |
|---|---|---|
| 20260001 | 系统管理员 | 平台审批及报表 |
| 20260002 | 社联管理员 | 换届、公开活动、场地、建团审批及统计 |
| 20260003 | 计算机协会社长 | 发起换届、入社审批、管理活动 |
| 20260004 | 街舞社社长 | 现场签到、场地申请 |
| 20260005 | 计算机协会正式成员 | 活动评价、接任确认 |
| 20260006 | 待审申请人 | 查看驳回意见，再申请加入计算机协会 |
| 20260007 | 候补学生 | 查看递补消息 |
| 20260008 | 普通学生 | 申请候补、验证内部活动限制 |

登录后，常用入口在顶部导航。点击右上角姓名可进入本角色的管理菜单。多角色演示请使用不同浏览器或独立浏览器配置，同一浏览器的普通标签页共享登录信息。

## 沿用旧库

全新安装与旧库升级是两条独立路径。原数据库及原始压缩包未被程序自动改写。先备份旧库，把备份恢复到一个测试副本，在该副本验证升级。升级时停止所有写入，使用 MySQL 8.0。

1. 在 mysql 客户端中先 `USE 旧库副本名;`，再运行 `SOURCE sql/preflight.sql;`。检查重复预约、非标准时段、绑定不一致和报名余量。根据实际记录解决冲突后重新检查。旧示例中“程序设计之夜”只有 2 条正式报名却标为 3 个名额，可以在确认仅是示例后把容量改为 2。
2. 对核对后的旧库副本执行一次 `SOURCE sql/upgrade-v2.sql;`。升级涉及 DDL，出错时从备份恢复到新副本再试。不要向旧库重新导入 schema.sql 或 demo-data.sql。
3. 设置 `$env:DB_NAME='旧库副本名'` 后启动应用。新表保留原始主键关系，按旧报名时间和记录号初始化候补顺序。旧版没有保存的驳回理由无法补回，历史上混用注销与驳回状态的社团需要依据审批日志人工复核。
4. 演示数据以导入时刻为基准。若沿用原来写死日期的旧数据，已过期的活动仍会保持历史时间。需要新演示场景时请单独使用空库。

## 开发与重新打包

建议使用 Node.js 22.12+ 或 24、npm 10+、JDK 17+ 和 Maven 3.8+。项目已保留前端依赖锁文件。第一次构建需下载依赖。

```powershell
cd frontend
npm ci
npm run build
cd ../backend
mvn clean package
```

Maven 在打包时把 `frontend/dist` 复制到静态资源目录。生成文件为 `backend/target/club-management-1.0.0.jar`。重新构建后运行该文件即可。也可从 backend 运行 `mvn spring-boot:run`，从 frontend 独立运行 `npm run dev`，访问 http://localhost:5173/。开发服务的 `CLUB_API` 环境变量可以指定后端地址。

| 环境变量 | 默认值或用途 |
|---|---|
| DB_HOST、DB_PORT | localhost、3306 |
| DB_NAME、DB_USER、DB_PASSWORD | club_db_v2、root、空密码。请用本机数据库账号设置 |
| SERVER_ADDRESS、SERVER_PORT | 127.0.0.1、8080 |
| JWT_SECRET | 可传入随机生成的 32 字节或更长的 Base64 密钥。留空时每次启动重新生成，重启后需重新登录 |

保留本地演示配置，不要直接将演示账号、空密码或本地数据源配置用于公网部署。启动报数据库连接错误时，请检查 MySQL 服务、账号、端口、库名及表是否已导入。

## 目录

- `frontend/src` 包括页面、公共导航、路由、状态管理及接口请求。
- `backend/src/main` 包括业务代码、数据库访问和服务配置。
- `schema.sql` 为新库表结构，`sql/` 含演示数据、升级预检及升级脚本。
- `tests/acceptance.py` 用于独立演示库的 API 验收。会创建用户并变更社团、报名和审批数据。
- [功能说明与演示步骤](docs/功能与演示.md) 记录变更和数据规则。
- [测试说明](docs/测试说明.md) 提供复测方式。

## 原版项目分工

| 成员 | 职责 |
|---|---|
| 张斯元（组长） | 前端全部页面、数据库环境与 SQL 维护、文档共同维护 |
| 王蓉 | 后端：用户认证、社团、成员资格模块 |
| 赵梦涵 | 后端：活动、场地、统计、公告模块 |

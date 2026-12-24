<#
  BioTools 本地一键部署
  ======================================================================
  一条命令从零把这个项目跑在本机：
      环境自检 → 建库导数据 → 写连接配置 → 编译 → 部署 → 启动 → 打开浏览器

  最简用法（双击 oneclick-deploy.bat，或在项目根目录执行）：
      .\deploy\local\oneclick-deploy.ps1

  常用参数：
      -ResetData              先删库再重建（数据被清空，演示前想回到初始状态时用）
      -War                    打 war 包方式部署（默认是目录部署，热更新更快）
      -TomcatHome "D:\apache-tomcat-11.0.30"
      -MysqlExe "C:\mysql\bin\mysql.exe"
      -DbPassword "你的口令"   默认 root / 123456
      -SkipStart              只部署不启动
      -SkipOpen               不自动打开浏览器

  前置条件：JDK 17、Tomcat 10/11（Jakarta EE）、MySQL 8 已装好并能连上。
  ======================================================================
#>
param(
    [string]$JavaHome   = "",
    [string]$TomcatHome = "",
    [string]$MysqlExe   = "",
    [string]$DbHost     = "127.0.0.1",
    [int]   $DbPort     = 3306,
    [string]$DbName     = "bioinfo_db",
    [string]$DbUser     = "root",
    [string]$DbPassword = "123456",
    [switch]$ResetData,
    [switch]$War,
    [switch]$SkipStart,
    [switch]$SkipOpen
)

$ErrorActionPreference = "Stop"
$root     = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$appName  = "bioinfo"
$webSrc   = Join-Path $root "src\main\webapp"
$classesDir = Join-Path $webSrc "WEB-INF\classes"
$dbDir    = Join-Path $root "db"
$started  = Get-Date

function Step([int]$n, [int]$total, [string]$title) {
    Write-Host ""
    Write-Host ("[{0}/{1}] {2}" -f $n, $total, $title) -ForegroundColor Cyan
}
function Ok([string]$msg)   { Write-Host "      OK   $msg" -ForegroundColor Green }
function Warn([string]$msg) { Write-Host "      注意 $msg" -ForegroundColor Yellow }
function Die([string]$msg)  { Write-Host "      失败 $msg" -ForegroundColor Red; throw $msg }

$total = if ($SkipStart) { 5 } else { 6 }

# ----------------------------------------------------------------------
# 1. 环境自检
# ----------------------------------------------------------------------
Step 1 $total "环境自检（JDK / Tomcat / MySQL）"

# --- JDK：PATH 里没有时按 JAVA_HOME 和常见安装目录兜底查找 ---
if ($JavaHome) {
    if (-not (Test-Path (Join-Path $JavaHome "bin\javac.exe"))) { Die "指定的 -JavaHome 下没有 bin\javac.exe：$JavaHome" }
    $env:JAVA_HOME = $JavaHome
}
$javacPath = $null
if ($env:JAVA_HOME -and (Test-Path (Join-Path $env:JAVA_HOME "bin\javac.exe"))) {
    $javacPath = Join-Path $env:JAVA_HOME "bin\javac.exe"
}
if (-not $javacPath) {
    $c = Get-Command javac.exe -ErrorAction SilentlyContinue
    if ($c) { $javacPath = $c.Source }
}
if (-not $javacPath) {
    $javacPath = @(
        (Get-ChildItem "C:\Program Files\Java\*\bin\javac.exe" -ErrorAction SilentlyContinue),
        (Get-ChildItem "C:\Program Files\Eclipse Adoptium\*\bin\javac.exe" -ErrorAction SilentlyContinue),
        (Get-ChildItem "C:\Program Files\Microsoft\jdk*\bin\javac.exe" -ErrorAction SilentlyContinue),
        (Get-ChildItem "C:\Program Files\Amazon Corretto\*\bin\javac.exe" -ErrorAction SilentlyContinue),
        (Get-ChildItem "C:\Program Files\Zulu\*\bin\javac.exe" -ErrorAction SilentlyContinue)
    ) | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $javacPath) {
    Die "未找到 javac。请安装 JDK 17（建议 Temurin/Oracle），或用 -JavaHome 指定 JDK 目录"
}
$jdkBin = Split-Path $javacPath
if (-not $env:JAVA_HOME -or -not (Test-Path (Join-Path $env:JAVA_HOME "bin\javac.exe"))) {
    $env:JAVA_HOME = Split-Path $jdkBin
}
# build.ps1 直接调用 javac/jar，依赖 PATH，这里补进去
if (($env:PATH -split ';') -notcontains $jdkBin) { $env:PATH = "$jdkBin;$env:PATH" }
if (-not (Get-Command jar.exe -ErrorAction SilentlyContinue)) { Die "JDK 目录里没有 jar.exe：$jdkBin" }
Ok ("JDK  " + ((& $javacPath -version 2>&1) -join " ") + "  [" + $jdkBin + "]")

if (-not $TomcatHome) {
    $cand = @(
        $env:CATALINA_HOME,
        "C:\Program Files\Apache Software Foundation\Tomcat 11.0",
        "C:\Program Files\Apache Software Foundation\Tomcat 10.1",
        "C:\apache-tomcat-11.0.30"
    ) | Where-Object { $_ -and (Test-Path (Join-Path $_ "lib\servlet-api.jar")) } | Select-Object -First 1
    if (-not $cand) { Die "未找到 Tomcat，请用 -TomcatHome 指定安装目录（需含 lib\servlet-api.jar）" }
    $TomcatHome = $cand
}
if (-not (Test-Path (Join-Path $TomcatHome "lib\servlet-api.jar"))) {
    Die "目录里没有 lib\servlet-api.jar，不像是 Tomcat 10/11：$TomcatHome"
}
Ok ("Tomcat  " + $TomcatHome)

if (-not $MysqlExe) {
    $cmd = Get-Command mysql.exe -ErrorAction SilentlyContinue
    if ($cmd) {
        $MysqlExe = $cmd.Source
    } else {
        $MysqlExe = @(
            Get-ChildItem "C:\Program Files\MySQL\*\bin\mysql.exe" -ErrorAction SilentlyContinue
            Get-ChildItem "D:\Program Files\MySQL\*\bin\mysql.exe" -ErrorAction SilentlyContinue
        ) | Select-Object -First 1 -ExpandProperty FullName
    }
}
if (-not $MysqlExe -or -not (Test-Path $MysqlExe)) {
    Die "未找到 mysql 客户端，请用 -MysqlExe 指定（形如 C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe）"
}
Ok ("MySQL  " + $MysqlExe)

# ----------------------------------------------------------------------
# 2. 数据库
# ----------------------------------------------------------------------
Step 2 $total "准备数据库（$DbUser@$DbHost`:$DbPort / $DbName）"

function Invoke-Mysql([string]$sql) {
    $out = & $MysqlExe --default-character-set=utf8mb4 -h $DbHost -P $DbPort -u $DbUser "-p$DbPassword" -N -B -e $sql 2>$null
    if ($LASTEXITCODE -ne 0) { Die "执行 SQL 失败，请检查 MySQL 是否启动、账号口令是否正确：$sql" }
    return $out
}
function Import-SqlFile([string]$file) {
    if (-not (Test-Path $file)) { Die "缺少 SQL 文件：$file" }
    $line = '"{0}" --default-character-set=utf8mb4 -h {1} -P {2} -u {3} -p{4} < "{5}"' -f `
        $MysqlExe, $DbHost, $DbPort, $DbUser, $DbPassword, $file
    & cmd.exe /c $line
    if ($LASTEXITCODE -ne 0) { Die "导入失败：$file" }
}

$null = Invoke-Mysql "SELECT 1;"
Ok "MySQL 连接正常"

$exists = (Invoke-Mysql ("SELECT SCHEMA_NAME FROM information_schema.SCHEMATA WHERE SCHEMA_NAME='{0}';" -f $DbName)) -join ""
if ($ResetData -and $exists -match [regex]::Escape($DbName)) {
    $null = Invoke-Mysql ("DROP DATABASE IF EXISTS ``{0}``;" -f $DbName)
    Ok "已按 -ResetData 删除旧库"
    $exists = ""
}

if ($exists -notmatch [regex]::Escape($DbName)) {
    Import-SqlFile (Join-Path $dbDir "schema.sql")
    Import-SqlFile (Join-Path $dbDir "seed_data.sql")
    Import-SqlFile (Join-Path $dbDir "seed_admin.sql")
    Ok "库已创建并导入表结构与初始数据"
} else {
    $cnt = (Invoke-Mysql ("SELECT COUNT(*) FROM {0}.bio_tool;" -f $DbName)) -join ""
    if ($cnt -match '^\d+$' -and [int]$cnt -gt 0) {
        Ok "库已存在，现有工具 $cnt 条（要重建请加 -ResetData）"
    } else {
        Import-SqlFile (Join-Path $dbDir "seed_data.sql")
        Import-SqlFile (Join-Path $dbDir "seed_admin.sql")
        Ok "库存在但数据为空，已补导初始数据"
    }
}

$tools = (Invoke-Mysql ("SELECT COUNT(*) FROM {0}.bio_tool;" -f $DbName)) -join ""
$cats  = (Invoke-Mysql ("SELECT COUNT(*) FROM {0}.bio_category;" -f $DbName)) -join ""
$users = (Invoke-Mysql ("SELECT COUNT(*) FROM {0}.sys_user;" -f $DbName)) -join ""
Ok "数据核对：tools=$tools  cats=$cats  users=$users"

# ----------------------------------------------------------------------
# 3. 写数据库连接配置（不进 Git，见 .gitignore）
# ----------------------------------------------------------------------
Step 3 $total "生成 WEB-INF/classes/db.properties"

New-Item -ItemType Directory -Force -Path $classesDir | Out-Null
$propsPath = Join-Path $classesDir "db.properties"
$url = "jdbc:mysql://{0}:{1}/{2}?useUnicode=true&characterEncoding=utf8&useSSL=false&serverTimezone=Asia/Shanghai&allowPublicKeyRetrieval=true" -f $DbHost, $DbPort, $DbName
$content = @"
# 由 deploy/local/oneclick-deploy.ps1 自动生成，含明文口令，已被 .gitignore 排除
jdbc.driver=com.mysql.cj.jdbc.Driver
jdbc.url=$url
jdbc.username=$DbUser
jdbc.password=$DbPassword
"@
Set-Content -LiteralPath $propsPath -Value $content -Encoding UTF8
Ok "已写入 $propsPath"

# ----------------------------------------------------------------------
# 4. 编译
# ----------------------------------------------------------------------
Step 4 $total "编译 Java 源码"
if ($War) {
    & (Join-Path $root "build.ps1") -War
} else {
    & (Join-Path $root "build.ps1")
}
if ($LASTEXITCODE -ne 0) { Die "编译失败，请看上面的 javac 报错" }
# build.ps1 不清空 classes，但若被清过需补回连接配置
if (-not (Test-Path $propsPath)) { Set-Content -LiteralPath $propsPath -Value $content -Encoding UTF8 }
Ok "编译完成"

# ----------------------------------------------------------------------
# 5. 部署
# ----------------------------------------------------------------------
Step 5 $total "部署到 Tomcat webapps\$appName"
$target = Join-Path $TomcatHome "webapps\$appName"
$warTarget = Join-Path $TomcatHome "webapps\$appName.war"

if (Test-Path $warTarget) { Remove-Item $warTarget -Force; Warn "已移除旧的 $appName.war，避免与目录部署冲突" }

if ($War) {
    $warSrc = Join-Path $root "dist\bioinfo.war"
    if (-not (Test-Path $warSrc)) { Die "未找到 $warSrc" }
    Copy-Item $warSrc $warTarget -Force
    Ok "已投放 war：$warTarget"
} else {
    New-Item -ItemType Directory -Force -Path $target | Out-Null
    $robocopy = Join-Path $env:SystemRoot "System32\robocopy.exe"
    if (Test-Path $robocopy) {
        & $robocopy $webSrc $target /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
        $rc = $LASTEXITCODE
        if ($rc -ge 8) { Die "复制文件失败，robocopy 退出码 $rc" }
    } else {
        # 兜底：无 robocopy 时整体覆盖（Tomcat 未启动时文件不会被占用）
        Write-Host "      未找到 robocopy，改用 Copy-Item 覆盖同步"
        Copy-Item (Join-Path $webSrc "*") $target -Recurse -Force
    }
    Ok "已同步到 $target"
}

if ($SkipStart) {
    Write-Host ""
    Write-Host "已按 -SkipStart 跳过启动。手动启动：$TomcatHome\bin\startup.bat" -ForegroundColor Yellow
    return
}

# ----------------------------------------------------------------------
# 6. 启动 + 健康检查 + 打开浏览器
# ----------------------------------------------------------------------
Step 6 $total "启动 Tomcat 并等待应用就绪"

$portBusy = $null
try { $portBusy = Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue } catch { }
if ($portBusy) {
    Warn "8080 已在监听，视为 Tomcat 已运行，跳过启动（新部署的文件由容器自动重载）"
} else {
    $svc = Get-Service -Name "Tomcat11", "Tomcat11.0", "Tomcat" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($svc) {
        try {
            Start-Service -Name $svc.Name -ErrorAction Stop
            Ok "已通过服务启动：$($svc.Name) -> $((Get-Service $svc.Name).Status)"
        } catch {
            Warn "服务启动被拒（多半是权限），改用 startup.bat"
            Start-Process -FilePath (Join-Path $TomcatHome "bin\startup.bat") -WorkingDirectory $TomcatHome -WindowStyle Hidden
            Ok "已用 startup.bat 拉起 Tomcat"
        }
    } else {
        Start-Process -FilePath (Join-Path $TomcatHome "bin\startup.bat") -WorkingDirectory $TomcatHome -WindowStyle Hidden
        Ok "未注册服务，已用 startup.bat 拉起 Tomcat"
    }
}

$url = "http://localhost:8080/$appName/tools"
$state = 0
for ($i = 1; $i -le 40; $i++) {
    Start-Sleep -Seconds 2
    try {
        $resp = Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
        $state = $resp.StatusCode
        if ($state -eq 200) { break }
    } catch { $state = 0 }
}
if ($state -ne 200) {
    Die "应用 40 次探测仍未就绪，请查看 $TomcatHome\logs\catalina.*.log"
}
Ok "应用返回 200"

if (-not $SkipOpen) { Start-Process $url }

$cost = [int]((Get-Date) - $started).TotalSeconds
Write-Host ""
Write-Host "======================================================" -ForegroundColor Green
Write-Host " 部署完成，用时 ${cost} 秒" -ForegroundColor Green
Write-Host "======================================================" -ForegroundColor Green
Write-Host " 访问地址 : $url"
Write-Host " 管理后台 : http://localhost:8080/$appName/admin"
Write-Host " 演示账号 : admin / admin123     普通用户 : demo / demo123"
Write-Host " 数据库   : $DbName @ $DbHost`:$DbPort（$tools 个工具 / $cats 个分类）"
Write-Host " 停止服务 : $TomcatHome\bin\shutdown.bat"
Write-Host ""

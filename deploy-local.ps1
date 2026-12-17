<#
  本地一键部署脚本：编译 → 复制到 Tomcat webapps → 启动 Tomcat
  用法：
    .\deploy-local.ps1
    .\deploy-local.ps1 -SkipStart     只部署不启动（用于 Tomcat 已在运行时热更新）
#>
param(
    [switch]$SkipStart
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$tomcat = if ($env:CATALINA_HOME) { $env:CATALINA_HOME } else { "C:\Program Files\Apache Software Foundation\Tomcat 11.0" }
$appName = "bioinfo"
$target = Join-Path $tomcat "webapps\$appName"

Write-Host "[1/3] 编译 Java 源码"
& "$root\build.ps1"

Write-Host "[2/3] 部署到 $target"
& robocopy "$root\src\main\webapp" $target /MIR /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { throw "复制部署文件失败，退出码 $LASTEXITCODE" }

if (-not $SkipStart) {
    Write-Host "[3/3] 启动 Tomcat 服务"
    $service = Get-Service -Name "Tomcat11" -ErrorAction SilentlyContinue
    if ($service) {
        if ($service.Status -ne "Running") { Start-Service -Name "Tomcat11" }
        Write-Host "Tomcat 服务状态：$((Get-Service Tomcat11).Status)"
    } else {
        Write-Host "未找到 Tomcat11 服务，请手动执行：$tomcat\bin\startup.bat"
    }
}

Write-Host "访问地址：http://localhost:8080/$appName/tools"
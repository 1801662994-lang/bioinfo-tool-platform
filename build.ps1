<#
  编译脚本：把 src/main/java 编译到 WEB-INF/classes，并可选打成 war 包
  用法：
    .\build.ps1            仅编译
    .\build.ps1 -War       编译并打包 dist\bioinfo.war
#>
param(
    [switch]$War
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$tomcat = if ($env:CATALINA_HOME) { $env:CATALINA_HOME } else { "C:\Program Files\Apache Software Foundation\Tomcat 11.0" }

$servletApi = Join-Path $tomcat "lib\servlet-api.jar"
$jspApi = Join-Path $tomcat "lib\jsp-api.jar"
if (-not (Test-Path $servletApi)) { throw "未找到 Tomcat 的 servlet-api.jar，请检查路径：$servletApi" }

$mysqlJar = (Get-ChildItem "$root\src\main\webapp\WEB-INF\lib\mysql-connector*.jar" | Select-Object -First 1).FullName
$classesDir = "$root\src\main\webapp\WEB-INF\classes"
New-Item -ItemType Directory -Force -Path $classesDir | Out-Null

$sources = Get-ChildItem "$root\src\main\java" -Recurse -Filter *.java | ForEach-Object { $_.FullName }
if ($sources.Count -eq 0) { throw "没有找到 Java 源文件" }

Write-Host "编译 $($sources.Count) 个源文件 ..."
& javac -encoding UTF-8 -source 17 -target 17 -cp "$servletApi;$mysqlJar" -d $classesDir $sources
if ($LASTEXITCODE -ne 0) { throw "编译失败" }

Write-Host "编译完成：$classesDir"

if ($War) {
    $distDir = "$root\dist"
    New-Item -ItemType Directory -Force -Path $distDir | Out-Null
    $warPath = "$distDir\bioinfo.war"
    if (Test-Path $warPath) { Remove-Item $warPath -Force }
    & jar -cf $warPath -C "$root\src\main\webapp" .
    if ($LASTEXITCODE -ne 0) { throw "打包失败" }
    Write-Host "已生成 war 包：$warPath"
}
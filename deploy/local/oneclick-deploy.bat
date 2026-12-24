@echo off
chcp 65001 >nul
title BioTools 本地一键部署
cd /d "%~dp0"

net session >nul 2>&1
if errorlevel 1 (
    echo [提示] 当前不是管理员权限。若 Tomcat 以 Windows 服务方式运行，可能启动失败。
    echo        建议右键本文件选择"以管理员身份运行"。现在继续执行……
    echo.
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0oneclick-deploy.ps1" %*
set RC=%ERRORLEVEL%

echo.
if not "%RC%"=="0" (
    echo [失败] 退出码 %RC%，请查看上方红色报错信息。
) else (
    echo [完成] 部署结束，浏览器已自动打开。
)
echo.
pause

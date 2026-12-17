@echo off
rem 本机以控制台方式启动 Tomcat（无需管理员权限启动服务）
set "CATALINA_HOME=C:\Program Files\Apache Software Foundation\Tomcat 11.0"
cd /d "%CATALINA_HOME%\bin"
catalina.bat run > "%CATALINA_HOME%\logs\console-launch.out" 2>&1
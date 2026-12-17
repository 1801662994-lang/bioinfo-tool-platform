#!/bin/bash
# 06 修复：JAVA_HOME 指向真实 JRE 路径、移除 nginx 默认站点
set -u

echo "===== 检查 jre 符号链接 ====="
ls -l /usr/lib/jvm/jre-17/bin/java

echo "===== 修正 systemd 里的 JAVA_HOME ====="
sudo sed -i 's#^Environment=JAVA_HOME=.*#Environment=JAVA_HOME=/usr/lib/jvm/jre-17#' /etc/systemd/system/tomcat.service
grep '^Environment=JAVA_HOME' /etc/systemd/system/tomcat.service

echo "===== 移除 nginx.conf 内置默认 server 块 ====="
sudo python3 - <<'PY'
p = '/etc/nginx/nginx.conf'
s = open(p).read()
i = s.find('    server {')
if i == -1:
    print('没有找到默认 server 块')
else:
    depth, j = 0, i
    while j < len(s):
        if s[j] == '{':
            depth += 1
        elif s[j] == '}':
            depth -= 1
            if depth == 0:
                break
        j += 1
    s = s[:i] + '    # 默认站点已移除，业务站点见 conf.d/bioinfo.conf\n' + s[j+1:]
    open(p, 'w').write(s)
    print('已移除默认 server 块')
PY

echo "===== 重启 Tomcat ====="
sudo systemctl daemon-reload
sudo systemctl restart tomcat
sleep 25
sudo systemctl is-active tomcat
sudo ss -lntp | grep 8080 || echo "8080 未监听（看日志）"

echo "===== Tomcat 直连 ====="
for u in /bioinfo/tools /bioinfo/tool?id=1 /bioinfo/login /bioinfo/register; do
  echo "$u -> $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8080$u)"
done

echo "===== Nginx ====="
sudo nginx -t 2>&1 | tail -2
sudo systemctl reload nginx
sleep 2
for u in / /bioinfo/tools "/bioinfo/tools?cat=3" "/bioinfo/tools?q=%E7%BB%84%E8%A3%85" /bioinfo/tool?id=1 /bioinfo/login; do
  echo "$u -> $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1$u)"
done
echo "首页 BWA 出现次数: $(curl -s http://127.0.0.1/bioinfo/tools | grep -c BWA)"
curl -s http://127.0.0.1/bioinfo/tools | grep -o '课程作业' | head -1

echo "===== 出错日志（若有）====="
sudo tail -5 /opt/tomcat/logs/catalina.out 2>/dev/null | tail -5

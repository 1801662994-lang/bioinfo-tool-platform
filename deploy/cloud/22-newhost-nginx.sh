#!/bin/bash
# 22 新主机 Nginx 反代 + 自签 HTTPS（SAN 含新公网 IP）
set -u
log(){ echo "[$(date '+%F %T')] $*"; }
IP=118.178.184.19

log "1/6 生成自签证书（SAN: ${IP}）"
mkdir -p /etc/pki/tls/certs /etc/pki/tls/private
openssl req -x509 -nodes -newkey rsa:2048 -days 1095 \
  -keyout /etc/pki/tls/private/bioinfo.key \
  -out /etc/pki/tls/certs/bioinfo.crt \
  -subj "/C=CN/ST=Jiangsu/L=Nanjing/O=BioTools/CN=${IP}" \
  -addext "subjectAltName=IP:${IP},IP:127.0.0.1,DNS:localhost" 2>&1 | tail -2
chmod 600 /etc/pki/tls/private/bioinfo.key
openssl x509 -in /etc/pki/tls/certs/bioinfo.crt -noout -subject -enddate

log "2/6 写站点配置（80 + 443 双栈）"
cat > /etc/nginx/conf.d/bioinfo.conf <<'NGX'
server {
    listen 80 default_server;
    server_name _;

    access_log /var/log/nginx/bioinfo.access.log;
    error_log  /var/log/nginx/bioinfo.error.log;

    location = / {
        return 302 /bioinfo/tools;
    }

    location /bioinfo/ {
        proxy_pass http://127.0.0.1:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 60s;
        client_max_body_size 8m;
    }
}

server {
    listen 443 ssl default_server;
    http2 on;
    server_name _;

    ssl_certificate     /etc/pki/tls/certs/bioinfo.crt;
    ssl_certificate_key /etc/pki/tls/private/bioinfo.key;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    access_log /var/log/nginx/bioinfo.access.log;
    error_log  /var/log/nginx/bioinfo.error.log;

    location = / {
        return 302 /bioinfo/tools;
    }

    location /bioinfo/ {
        proxy_pass http://127.0.0.1:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 60s;
        client_max_body_size 8m;
    }
}
NGX

log "3/6 移除 nginx.conf 自带默认 server（防抢占 80）"
python3 - <<'PY'
p = '/etc/nginx/nginx.conf'
s = open(p).read()
if 'default_server' in s:
    i = 0
    removed = 0
    while True:
        idx = s.find('server {', i)
        if idx == -1:
            break
        k = s.find('{', idx)
        depth = 1
        j = k + 1
        while j < len(s) and depth > 0:
            if s[j] == '{':
                depth += 1
            elif s[j] == '}':
                depth -= 1
            j += 1
        block = s[idx:j]
        if 'default_server' in block:
            s = s[:idx] + s[j:]
            i = idx
            removed += 1
        else:
            i = j
    open(p, 'w').write(s)
    print('已移除默认 server 块:', removed)
else:
    print('无默认 server 块')
PY

log "4/6 SELinux 网络访问许可"
if [ "$(getenforce)" = "Enforcing" ]; then
  setsebool -P httpd_can_network_connect 1 && echo "SELinux: 已放行 nginx 反代"
else
  echo "SELinux: $(getenforce)"
fi

log "5/6 启动 Nginx"
nginx -t 2>&1
systemctl enable --now nginx
systemctl is-active nginx
ss -lntp | grep -E ':(80|443)'

log "6/6 本机验证"
echo "http  /bioinfo/tools -> $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1/bioinfo/tools)"
echo "https /bioinfo/tools -> $(curl -sk -o /dev/null -w '%{http_code}' https://127.0.0.1/bioinfo/tools)"
echo "http  根路径跳转 -> $(curl -s -o /dev/null -w '%{http_code} -> %{redirect_url}' http://127.0.0.1/)"
echo "https 首页含 BWA 次数: $(curl -sk https://127.0.0.1/bioinfo/tools | grep -c BWA)"

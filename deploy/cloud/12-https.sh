#!/bin/bash
# 12 开启 HTTPS：自签证书（SAN 含公网 IP）+ 443 站点
set -u

echo "===== 1) 生成自签证书 ====="
if [ ! -f /etc/pki/tls/certs/bioinfo.crt ]; then
  sudo openssl req -x509 -nodes -newkey rsa:2048 -days 825 \
    -keyout /etc/pki/tls/private/bioinfo.key \
    -out /etc/pki/tls/certs/bioinfo.crt \
    -subj "/C=CN/ST=Jiangsu/L=Nanjing/O=BioTools Course Project/CN=47.118.27.133" \
    -addext "subjectAltName=IP:47.118.27.133,DNS:localhost" 2>&1 | tail -3
  sudo chmod 600 /etc/pki/tls/private/bioinfo.key
  sudo chmod 644 /etc/pki/tls/certs/bioinfo.crt
  echo "证书已生成"
else
  echo "证书已存在，跳过"
fi

echo "===== 2) 证书信息 ====="
sudo openssl x509 -in /etc/pki/tls/certs/bioinfo.crt -noout -subject -dates -ext subjectAltName 2>/dev/null

echo "===== 3) 下发 nginx 配置并 reload ====="
sudo install -o root -g root -m 644 /tmp/nginx-bioinfo-ssl.conf /etc/nginx/conf.d/bioinfo.conf
sudo nginx -t 2>&1 | tail -2
sudo systemctl reload nginx
sleep 2
sudo ss -lntp | grep -E ':(80|443)\b'

echo "===== 4) HTTPS 本机验证（-k 跳过自签校验）====="
for u in / /bioinfo/tools "/bioinfo/tools?cat=3" /bioinfo/tool?id=1; do
  echo "$u -> $(curl -sk -o /dev/null -w '%{http_code} %{http_version}' https://127.0.0.1$u)"
done

echo "===== 5) TLS 与证书握手细节 ====="
echo | openssl s_client -connect 127.0.0.1:443 -servername 47.118.27.133 2>/dev/null | grep -E 'Protocol|Cipher|subject=|issuer=|Verify return code'
curl -sk -o /dev/null -w "重定向: %{http_code} -> %{redirect_url}\n" https://127.0.0.1/

echo "===== 6) 页面内容校验 ====="
curl -sk https://127.0.0.1/bioinfo/tools | grep -c BWA | sed 's/^/HTTPS 首页 BWA 次数: /'

echo "===== 7) firewall ====="
sudo firewall-cmd --list-services 2>/dev/null || true
sudo firewall-cmd --list-ports 2>/dev/null || true

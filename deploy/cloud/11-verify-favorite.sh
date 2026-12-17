#!/bin/bash
# 11 验证线上收藏修复：back 值正确、302 目标正确、恶意 back 被拦截
set -u
B=http://127.0.0.1/bioinfo
J=/tmp/ck_demo.txt
rm -f "$J"

echo "===== 1) 列表页 back 值 ====="
curl -s "$B/tools" | grep -o 'name="back" value="[^"]*"' | head -3

echo "===== 2) demo 登录 ====="
curl -s -o /dev/null -c "$J" -d "username=demo&password=demo123" "$B/login"
grep -q JSESSIONID "$J" && echo "登录 cookie 已获取"

echo "===== 3) 正常收藏（模拟列表页提交）====="
curl -s -o /dev/null -b "$J" -w "302 -> %{redirect_url}\n" -d "toolId=5&back=/bioinfo/tools" "$B/favorite"

echo "===== 4) 带筛选的 back ====="
curl -s -o /dev/null -b "$J" -w "302 -> %{redirect_url}\n" -d "toolId=6&back=/bioinfo/tools?page=2" "$B/favorite"

echo "===== 5) 旧的坏值 WEB-INF（应回退到 /bioinfo/tools）====="
curl -s -o /dev/null -b "$J" -w "302 -> %{redirect_url}\n" --data-urlencode "toolId=7" --data-urlencode "back=/bioinfo/WEB-INF/views/list.jsp" "$B/favorite"

echo "===== 6) 外站地址（应回退）====="
curl -s -o /dev/null -b "$J" -w "302 -> %{redirect_url}\n" --data-urlencode "toolId=8" --data-urlencode "back=https://evil.example.com/" "$B/favorite"

echo "===== 7) 跳转目标是否真的 200 ====="
for u in /bioinfo/tools /bioinfo/tool?id=5; do
  echo "$u -> $(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1$u")"
done

echo "===== 8) 我的收藏里是否出现刚才的工具 ====="
curl -s -b "$J" "$B/favorite" | grep -oE 'DIAMOND|HISAT2|STAR|MUSCLE|MAFFT' | sort -u

echo "===== 9) 清理测试收藏（只删 demo 本次产生的）====="
sudo mysql -e "DELETE FROM bioinfo_db.user_favorite WHERE user_id=(SELECT id FROM bioinfo_db.sys_user WHERE username='demo');"
sudo mysql -N -e "SELECT CONCAT('demo 剩余收藏=', COUNT(*)) FROM bioinfo_db.user_favorite WHERE user_id=(SELECT id FROM bioinfo_db.sys_user WHERE username='demo');"

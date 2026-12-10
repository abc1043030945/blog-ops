#!/usr/bin/env bash
# 03 Nginx：装 Nginx，反代到 Halo，先把 HTTP 跑通（证书交给 05 签）
# 用法：sudo DOMAIN=gxx196.xyz bash setup/03-nginx.sh
set -euo pipefail

DOMAIN="${DOMAIN:?必须设置 DOMAIN，例如 DOMAIN=gxx196.xyz}"
UPSTREAM="${UPSTREAM:-127.0.0.1:8090}"

echo "==> 安装 Nginx"
apt-get -y install nginx

echo "==> 删掉默认站点（否则会抢占 80 的 default_server）"
rm -f /etc/nginx/sites-enabled/default

echo "==> 写入站点配置"
cat > /etc/nginx/conf.d/blog.conf <<EOF
server {
    listen 80;
    server_name ${DOMAIN} www.${DOMAIN};

    client_max_body_size 100m;

    location / {
        proxy_pass http://${UPSTREAM};
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
EOF

echo "==> 校验并重载"
nginx -t
systemctl enable nginx
systemctl reload nginx

echo
echo "  现在访问 http://${DOMAIN} 应该能看到 Halo（容器没起的话是 502）"
echo "  下一步跑 05-tls.sh 签证书，它会自动在这份配置里补 443 段。"
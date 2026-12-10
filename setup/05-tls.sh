#!/usr/bin/env bash
# 05 TLS：用 certbot 给域名签 Let's Encrypt 证书，并让它自动改写 Nginx 配置
# 用法：sudo DOMAIN=gxx196.xyz EMAIL=you@example.com bash setup/05-tls.sh
set -euo pipefail

DOMAIN="${DOMAIN:?必须设置 DOMAIN，例如 DOMAIN=gxx196.xyz}"
EMAIL="${EMAIL:-}"

echo "==> 安装 certbot 和 nginx 插件"
apt-get -y install certbot python3-certbot-nginx

echo "==> 申请证书"
ARGS=(-d "$DOMAIN" -d "www.${DOMAIN}" --nginx --agree-tos --redirect --non-interactive)
if [ -n "$EMAIL" ]; then
    ARGS+=(-m "$EMAIL")
else
    ARGS+=(--register-unsafely-without-email)
fi

certbot "${ARGS[@]}"

echo "==> 验证自动续期（不会真的签，只是演练）"
certbot renew --dry-run

echo "==> 续期任务"
systemctl list-timers | grep -i certbot || true

echo
echo "  证书路径：/etc/letsencrypt/live/${DOMAIN}/"
echo "  续期由 systemd timer 负责，不用手动干预。"
echo "  之后可以用 curl -I https://${DOMAIN} 看是不是 200/301，有没有 HSTS 头。"
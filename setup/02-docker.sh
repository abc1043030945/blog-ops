#!/usr/bin/env bash
# 02 Docker：从官方 apt 源安装 Docker Engine 和 Compose 插件
# 用法：sudo NEW_USER=deploy bash setup/02-docker.sh
set -euo pipefail

NEW_USER="${NEW_USER:-deploy}"

echo "==> 添加 Docker 官方 GPG 密钥"
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

echo "==> 添加 apt 源"
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
    > /etc/apt/sources.list.d/docker.list

apt-get update

echo "==> 安装 Docker（不用 curl | sh，方便回滚和排查）"
apt-get -y install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

echo "==> 把 ${NEW_USER} 加入 docker 组"
usermod -aG docker "$NEW_USER"

echo "==> 版本"
docker --version
docker compose version

echo
echo "  注意：docker 组权限要重新登录才生效。当前会话执行 newgrp docker 即可，"
echo "  或者退出重连。"
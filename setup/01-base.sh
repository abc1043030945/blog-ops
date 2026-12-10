#!/usr/bin/env bash
# 01 基础环境：更新系统、设置时区、建运维用户、装常用工具
# 用法：sudo NEW_USER=deploy bash setup/01-base.sh
set -euo pipefail

NEW_USER="${NEW_USER:-deploy}"
TIMEZONE="${TIMEZONE:-Asia/Shanghai}"

echo "==> 更新软件源并升级（首次会比较慢）"
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get -y upgrade

echo "==> 设置时区为 ${TIMEZONE}"
timedatectl set-timezone "$TIMEZONE"
timedatectl | head -3

echo "==> 安装基础工具"
apt-get -y install curl ca-certificates gnupg git vim ufw fail2ban

echo "==> 创建用户 ${NEW_USER}"
if id "$NEW_USER" >/dev/null 2>&1; then
    echo "    用户已存在，跳过"
else
    adduser --disabled-password --gecos "" "$NEW_USER"
    usermod -aG sudo "$NEW_USER"
    echo "    已创建，并加入 sudo 组"
fi

echo
echo "==> 下一步：把公钥写进 ${NEW_USER} 的 authorized_keys"
cat <<EOF
  在本地机器执行（把公钥内容替换进去）：

    ssh ${NEW_USER}@<服务器IP> "mkdir -p ~/.ssh && echo 'ssh-ed25519 AAAA...你的公钥' >> ~/.ssh/authorized_keys && chmod 700 ~/.ssh && chmod 600 ~/.ssh/authorized_keys"

  或者用 root 登录服务器后执行：

    sudo -u ${NEW_USER} mkdir -p /home/${NEW_USER}/.ssh
    echo '你的公钥' | sudo tee -a /home/${NEW_USER}/.ssh/authorized_keys
    sudo chown -R ${NEW_USER}:${NEW_USER} /home/${NEW_USER}/.ssh
    sudo chmod 700 /home/${NEW_USER}/.ssh
    sudo chmod 600 /home/${NEW_USER}/.ssh/authorized_keys

  公钥没写进去之前，不要执行 04-security.sh 里的「禁密码登录」，会把自己锁在外面。
EOF
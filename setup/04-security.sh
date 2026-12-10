#!/usr/bin/env bash
# 04 安全加固：fail2ban 白名单、ufw 放行、SSH 禁 root 禁密码
# 用法：sudo ADMIN_IP=1.2.3.4 bash setup/04-security.sh
#
# 顺序很重要：先给 fail2ban 配白名单，再让它启动。
# 反过来做，它回读历史日志时可能直接把你的当前 IP 封掉。
set -euo pipefail

ADMIN_IP="${ADMIN_IP:?必须设置 ADMIN_IP，填你日常登录用的出口 IP}"

echo "==> fail2ban：先写白名单，再启动"
cat > /etc/fail2ban/jail.local <<EOF
[DEFAULT]
ignoreip = 127.0.0.1/8 ::1 ${ADMIN_IP}
bantime = 3600
findtime = 3600
maxretry = 10

[sshd]
enabled = true
EOF

systemctl enable fail2ban
systemctl restart fail2ban
fail2ban-client status sshd || true

echo "==> ufw：先放行端口，再启用"
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable
ufw status verbose

echo "==> SSH 加固"
cat > /etc/ssh/sshd_config.d/00-hardening.conf <<'EOF'
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
MaxAuthTries 3
EOF

echo "==> 先语法检查，通过了才重载"
sshd -t
systemctl reload ssh

echo
echo "  已完成。此时请保持当前会话不要关闭，另开一个窗口测试能否用密钥登录。"
echo "  确认能登录之后，再关掉现在这个窗口。"
echo
echo "  如果被锁在外面：用云控制台的 VNC/远程连接进系统，"
echo "  编辑 /etc/fail2ban/jail.local 把白名单补上，或者 systemctl stop fail2ban。"
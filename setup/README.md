# 从零重建

五个脚本，按编号顺序执行。**顺序不能乱**，尤其 03 必须在 05 之前——certbot 要读到 Nginx 里已经存在的 server 块，才知道要把证书补到哪。

## 前置条件

- Ubuntu 22.04（其他版本大概率也行，但没验证过）
- 有 root 权限或 sudo
- 域名的 A 记录已经指向这台机器的公网 IP（`@` 和 `www` 都要）
- 云平台安全组放行 22 / 80 / 443（**很多云默认只开 22，这是第一个坑**）

## 执行顺序

```bash
# 1. 基础环境：更新系统、时区、建用户
sudo NEW_USER=deploy bash setup/01-base.sh

# ↓ 先按 01 结尾的提示，把公钥写进 deploy 的 authorized_keys，再去跑 04

# 2. Docker
sudo NEW_USER=deploy bash setup/02-docker.sh

# 3. Nginx 反代（先只有 HTTP）
sudo DOMAIN=gxx196.xyz bash setup/03-nginx.sh

# 4. 安全加固（ADMIN_IP 一定要填对，填错了会被 fail2ban 锁在门外）
sudo ADMIN_IP=你的出口IP bash setup/04-security.sh

# 5. TLS 证书
sudo DOMAIN=gxx196.xyz EMAIL=你的邮箱 bash setup/05-tls.sh

# 6. 起应用
cd /opt/blog
cp .env.example .env    # 改成自己的数据库密码
docker compose up -d
```

## 每一步在干什么

| 脚本 | 作用 | 关键点 |
|---|---|---|
| `01-base.sh` | 更新系统、设时区 Asia/Shanghai、建 `deploy` 用户、装 ufw/fail2ban/git | 公钥要先写好才能进下一步 |
| `02-docker.sh` | 从官方 apt 源装 Docker Engine + Compose 插件 | 不用 `curl \| sh`，出问题能查能回滚 |
| `03-nginx.sh` | 装 Nginx，删默认站点，写反代配置 | 默认站点不删会抢 80 端口的 default_server |
| `04-security.sh` | fail2ban 白名单、ufw 放行、SSH 禁 root 禁密码 | **先配白名单再启动 fail2ban**，反过来会封自己 |
| `05-tls.sh` | certbot 签证书并改写 Nginx 配置 | 加 `--redirect` 自动做 HTTP→HTTPS 跳转 |

## 踩过的坑

`04-security.sh` 里那段顺序不是随便写的。我实际遇到过一次：fail2ban 装好启动，它回读 `/var/log/auth.log` 的历史记录，把我之前反复试密码的失败次数累加，直接封了我自己的出口 IP，22 端口全部超时。

所以脚本里是「先写 `ignoreip` 白名单 → 再 `systemctl restart fail2ban`」。这个顺序不能颠倒。

被锁的话，救援方式是云控制台的 VNC 登录，`systemctl stop fail2ban`，改完白名单再启动。

## 关于数据

`./data/` 不在仓库里，重建一台机器是**空的**。要恢复文章和账号，得单独把 `data/db` 和 `data/halo2` 搬过去：

```bash
# 老机器
docker compose down
sudo tar czf /tmp/blog-data.tar.gz -C /opt/blog data

# 新机器
cd /opt/blog
tar xzf /tmp/blog-data.tar.gz
docker compose up -d
```

## 和仓库根目录 nginx-blog.conf 的关系

根目录那份是**线上最终版**，含 certbot 自动生成的 443 段和 80 跳转段，作为参考留着。

`03-nginx.sh` 生成的是纯 HTTP 版本，因为那时候证书还没有。`05-tls.sh` 跑完，certbot 会自动把 443 段补进去，结果和根目录那份基本一致。
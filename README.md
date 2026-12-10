# blog-ops

一套跑在华为云香港 ECS 上的最小生产环境。目的不是"搭个博客"，而是把「能对外服务、会坏、坏了能修、能从 Git 重建」这件事完整走一遍。

线上：https://gxx196.xyz

## 架构

```
浏览器
  │  :443 / :80
  ▼
Nginx（宿主机 systemd）
  │  proxy_pass → 127.0.0.1:8090
  ▼
Halo 2（Docker，仅绑定回环）
  │  jdbc:postgresql://halodb:5432/halo
  ▼
PostgreSQL 15（Docker，数据落盘 ./data/db）
```

Nginx 负责 TLS 终止和 HTTP→HTTPS 跳转，证书由 certbot 签发，systemd timer 自动续期。Halo 和数据库只监听回环，公网只能从 443 进来。

## 技术栈

| 层 | 选型 |
|---|---|
| 系统 | Ubuntu 22.04 LTS |
| 实例 | 华为云 c6.large.2，2C4G，香港 |
| 容器 | Docker Engine + Docker Compose |
| 应用 | Halo 2 |
| 数据库 | PostgreSQL 15 |
| 入口 | Nginx + Let's Encrypt |
| 安全 | ufw、fail2ban、SSH 密钥登录（禁 root、禁密码） |

## 目录

```
/opt/blog
├── docker-compose.yml    # Halo + Postgres 编排
├── nginx-blog.conf       # 反代配置副本，线上在 /etc/nginx/conf.d/blog.conf
├── .gitignore            # 忽略 data/ 和 *.log
├── README.md
└── 坑.md                 # 故障档案：每个坑的现象、原因、修法
```

数据库和 Halo 的持久化数据都在 `./data/`，不进 Git。这是有意的——**配置在 Git 里，数据在磁盘上，机器可以随时扔掉重建**。

## 从零重建

完整的五个脚本在 [`setup/`](./setup)，带参数说明和踩坑提示。简版顺序：

1. `bash setup/01-base.sh` — 更新系统、设时区、建 `deploy` 用户、装基础工具
2. `bash setup/02-docker.sh` — 从官方 apt 源装 Docker 和 Compose
3. `bash setup/03-nginx.sh` — 装 Nginx、删默认站点、配反代（先只有 HTTP）
4. `bash setup/04-security.sh` — 配 fail2ban 白名单、ufw 放行、SSH 禁 root 禁密码
5. `bash setup/05-tls.sh` — certbot 签证书并自动改写 Nginx 配置
6. `cp .env.example .env` 填密码，`docker compose up -d`

Halo 首次启动会进安装向导，数据库填 `halodb:5432/halo`，用户 `halo`，密码就是 `.env` 里那个值。装完之后配置会写进 `./data/halo2/application.yaml`，之后改 `.env` 不会影响已有数据库。

## 故障档案

见 [坑.md](./坑.md)。记录了 7 个真实踩过的坑：fail2ban 把自己 IP 封了、heredoc 粘贴被终端截断、`restart: on-failure` 不覆盖正常关机等。

## 还没做的

- 数据库没有定时备份
- 没有监控和告警
- 镜像手动 pull，没有 CI/CD
- 单机，没有高可用

下一步计划：容器迁到 K8s、加 Prometheus + Grafana 监控、用 Ansible 把上面这些步骤自动化。
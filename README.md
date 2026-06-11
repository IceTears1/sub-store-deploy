<div align="center">

# Sub-Store Deploy

**一键部署 Sub-Store 订阅聚合管理平台到任意 Linux VPS**

![Docker](https://img.shields.io/badge/Docker-Ready-blue?logo=docker)
![Caddy](https://img.shields.io/badge/Caddy-HTTPS-green?logo=caddy)
![License](https://img.shields.io/badge/License-MIT-yellow)

</div>

## 简介

Sub-Store Deploy 是一个一键部署工具，帮助你快速在 Linux VPS 上搭建 [Sub-Store](https://github.com/sub-store-org/Sub-Store) 订阅聚合管理平台。Sub-Store 可以将多个机场订阅链接和自建代理节点合并成一条订阅链接，供 Clash、Sing-Box、Surge、V2RayN、Shadowrocket 等客户端使用。

## 为什么需要？

- 🔗 **统一管理**：将多个机场订阅和自建节点合并成一条链接
- 🔄 **自动更新**：订阅自动更新，节点变更无需手动修改客户端
- 🛡️ **安全访问**：HTTPS 加密 + 随机密钥路径保护你的订阅信息

## 架构图

```
客户端（Clash/Sing-Box/小火箭等）
        ↓ 一条订阅链接
Caddy（HTTPS 反向代理，自动证书，仅监听 443）
        ↓
Sub-Store Docker 容器（仅监听 127.0.0.1:3001）
        ↓
多个机场订阅 + 自建节点
```

## 快速开始

### 前置条件

| 项目 | 要求 |
|------|------|
| 服务器 | 任意 Linux VPS（Debian/Ubuntu/CentOS/Rocky/AlmaLinux/Fedora） |
| 域名 | 一个已解析到服务器 IP 的域名 |
| 端口 | 开放 80 和 443 端口 |
| 权限 | root 用户权限 |

### 一键安装

**方式一：curl 直接运行**

```bash
curl -fsSL https://raw.githubusercontent.com/your-username/sub-store-deploy/main/install.sh | sudo bash
```

**方式二：git clone 后运行**

```bash
git clone https://github.com/your-username/sub-store-deploy.git
cd sub-store-deploy
sudo bash install.sh
```

### 一键管理

安装完成后，使用以下命令打开管理工具：

```bash
substore
```

管理工具提供以下功能：
- 查看状态、日志
- 重启/更新 Sub-Store 和 Caddy
- 备份/还原数据
- 一键卸载

### 一键卸载

```bash
sudo bash uninstall.sh
```

## 使用流程

```
安装部署 → 打开网页 → 添加订阅/节点 → 创建组合订阅 → 获取链接 → 客户端导入
```

详细使用教程请查看 [docs/usage.md](docs/usage.md)

## 功能特性

- ✅ 一键安装，交互式配置
- ✅ 自动申请 HTTPS 证书（Let's Encrypt）
- ✅ 自动配置防火墙
- ✅ 随机生成 API 密钥路径
- ✅ 支持主流 Linux 发行版
- ✅ 管理工具一键操作
- ✅ 数据备份与还原
- ✅ 健康检查与 SSL 证书续期
- ✅ 完整的客户端配置指南

## 项目结构

```
sub-store-deploy/
├── README.md                 # 项目说明文档
├── CHANGELOG.md              # 更新日志
├── LICENSE                   # MIT 开源协议
├── SECURITY.md               # 安全策略
├── Makefile                  # 快捷命令
├── .gitignore                # Git 忽略规则
├── install.sh                # 一键安装脚本
├── manage.sh                 # 管理工具脚本
├── uninstall.sh              # 一键卸载脚本
├── config.example.env        # 配置文件模板
├── docker-compose.yml        # Docker Compose 模板
├── Caddyfile.example         # Caddy 配置模板
├── docs/
│   ├── usage.md              # 使用教程
│   ├── client-config.md      # 客户端配置指南
│   └── troubleshooting.md    # 常见问题排查
├── extras/
│   ├── healthcheck.sh        # 健康检查脚本
│   └── ssl-renew.sh          # SSL 证书续期检查
└── .github/
    ├── ISSUE_TEMPLATE/       # Issue 模板
    └── workflows/            # GitHub Actions
```

## 参与贡献

欢迎提交 Issue 和 Pull Request！

### 贡献流程

1. Fork 本仓库
2. 创建功能分支：`git checkout -b feature/your-feature`
3. 提交更改：`git commit -m 'feat: add some feature'`
4. 推送分支：`git push origin feature/your-feature`
5. 提交 Pull Request

### 提交规范

请使用 [Conventional Commits](https://www.conventionalcommits.org/) 规范：

- `feat:` 新功能
- `fix:` Bug 修复
- `docs:` 文档更新
- `style:` 代码格式（不影响功能）
- `refactor:` 重构
- `test:` 测试相关
- `chore:` 构建/工具相关

## 致谢

- [Sub-Store](https://github.com/sub-store-org/Sub-Store) - 订阅聚合管理平台
- [Caddy](https://caddyserver.com/) - 自动 HTTPS 反向代理
- [Docker](https://www.docker.com/) - 容器化部署

## License

[MIT License](LICENSE)

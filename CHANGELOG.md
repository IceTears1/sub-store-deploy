# 更新日志

本项目的所有重要更改都将记录在此文件。

格式基于 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，
版本号遵循 [语义化版本](https://semver.org/lang/zh-CN/)。

## [1.0.0] - 2026-06-11

### 新增

- 一键安装脚本 `install.sh`，支持 Debian/Ubuntu/CentOS/Rocky/AlmaLinux/Fedora
- 管理工具脚本 `manage.sh`，提供状态查看、日志、重启、更新、备份还原等功能
- 一键卸载脚本 `uninstall.sh`
- Docker Compose 部署模板
- Caddy 反向代理配置模板（自动 HTTPS 证书）
- 健康检查脚本 `extras/healthcheck.sh`
- SSL 证书续期检查脚本 `extras/ssl-renew.sh`
- GitHub Actions CI/CD 工作流
- 完整的项目文档：
  - 使用教程
  - 客户端配置指南
  - 常见问题排查
- GitHub Issue 模板（Bug 报告 / 功能建议）

### 安全

- API 密钥路径自动生成（32 位十六进制）
- Docker 容器仅绑定 127.0.0.1
- 防火墙自动配置
- Caddy 安全头配置
- 配置文件权限 600

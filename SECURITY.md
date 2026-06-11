# 安全策略

## 支持的版本

| 版本 | 支持状态 |
|------|----------|
| 1.0.x | ✅ 当前支持 |
| < 1.0 | ❌ 不再支持 |

## 安全设计

### API 密钥保护

- Sub-Store 使用随机生成的密钥路径（如 `/a3f5b8c1d2e4f6a7b9c0d1e2f3a4b5c6`）作为访问凭证
- 密钥路径在安装时自动生成，长度为 32 位十六进制字符
- 配置文件 `config.env` 权限设置为 `600`，仅 root 可读
- Docker 容器仅绑定 `127.0.0.1`，不直接暴露到公网

### 网络安全

- Caddy 反向代理提供 HTTPS 加密传输
- 自动申请和续期 Let's Encrypt 证书
- 防火墙规则禁止外部直接访问 Sub-Store 内部端口
- 安全头配置：
  - `X-Content-Type-Options: nosniff`
  - `X-Frame-Options: DENY`
  - `Referrer-Policy: no-referrer`
  - 移除 `Server` 头

### 数据安全

- Sub-Store 数据通过 Docker Volume 持久化存储
- 数据目录位于 `/opt/sub-store/data`
- 支持一键备份和还原功能
- 备份文件为 tar.gz 格式，可加密后存储到安全位置

## 报告安全漏洞

如果你发现安全漏洞，请**不要**在公开的 Issue 中报告。

### 报告方式

1. 通过 GitHub 的私有漏洞报告功能（Security Advisories）
2. 发送邮件到项目维护者邮箱

### 报告内容

请包含以下信息：

- 漏洞描述
- 复现步骤
- 影响范围
- 建议的修复方案（如有）

### 响应时间

- 确认收到：24 小时内
- 初步评估：72 小时内
- 修复发布：根据严重程度，7-30 天

## 安全最佳实践

### 服务器安全

1. **定期更新系统**
   ```bash
   # Debian/Ubuntu
   apt update && apt upgrade -y
   
   # CentOS/RHEL
   yum update -y
   ```

2. **使用 SSH 密钥登录，禁用密码登录**
   ```bash
   # /etc/ssh/sshd_config
   PasswordAuthentication no
   PermitRootLogin prohibit-password
   ```

3. **配置 fail2ban 防止暴力破解**
   ```bash
   apt install -y fail2ban
   systemctl enable fail2ban
   ```

4. **定期检查系统日志**
   ```bash
   journalctl -f
   tail -f /var/log/auth.log
   ```

### Sub-Store 安全

1. **定期更换密钥路径**
   - 编辑 `/opt/sub-store/config.env`
   - 修改 `SECRET_PATH`
   - 更新 `docker-compose.yml` 中的环境变量
   - 重启服务：`substore` → 3) 重启 Sub-Store

2. **定期备份数据**
   ```bash
   substore
   # 选择 7) 备份数据
   ```

3. **监控异常访问**
   ```bash
   # 查看 Caddy 访问日志
   tail -f /var/log/caddy/access.log
   
   # 查看异常请求
   grep -E "(404|403|500)" /var/log/caddy/access.log
   ```

4. **保持 Docker 和 Caddy 更新**
   ```bash
   # 更新 Docker
   curl -fsSL https://get.docker.com | sh
   
   # 更新 Caddy（apt 系）
   apt update && apt upgrade caddy
   
   # 更新 Sub-Store
   substore
   # 选择 4) 更新 Sub-Store
   ```

### 订阅安全

1. **不要分享包含密钥路径的完整 URL**
2. **定期检查订阅源的可信度**
3. **使用不同的 User-Agent 避免被识别**
4. **及时删除不再使用的订阅源**

## 已知安全限制

1. Sub-Store 本身不提供用户认证，依赖密钥路径进行访问控制
2. 如果密钥路径泄露，需要重新生成并更新所有客户端订阅链接
3. 备份文件未加密，建议在存储前进行加密处理

## 相关资源

- [Docker 安全最佳实践](https://docs.docker.com/develop/security-best-practices/)
- [Caddy 安全配置](https://caddyserver.com/docs/caddyfile/directives/header)
- [Linux 服务器安全加固](https://www.cisecurity.org/benchmark/linux)

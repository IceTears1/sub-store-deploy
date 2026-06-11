# 常见问题排查

## Q1: 安装时域名解析失败

**问题**：安装脚本提示 DNS 解析不匹配

**原因**：域名的 A 记录未指向当前服务器 IP

**解决**：
1. 登录域名管理后台
2. 添加 A 记录：
   - 主机记录：`sub`（或你的子域名前缀）
   - 记录类型：A
   - 记录值：你的服务器公网 IP
3. 等待 DNS 生效（通常 1-5 分钟）
4. 重新运行安装脚本

**验证**：
```bash
dig +short your-domain.com @8.8.8.8
```

---

## Q2: 安装完成后打不开网页

**问题**：浏览器访问地址显示无法连接

**排查步骤**：

1. **检查容器是否运行**
   ```bash
   docker ps | grep sub-store
   ```
   如果没有输出，运行：
   ```bash
   cd /opt/sub-store && docker compose up -d
   ```

2. **检查 Caddy 是否运行**
   ```bash
   systemctl status caddy
   ```
   如果未运行：
   ```bash
   systemctl restart caddy
   ```

3. **检查本地服务是否正常**
   ```bash
   curl -I http://127.0.0.1:3001/your-secret-path
   ```

4. **检查防火墙/安全组**
   - 云服务器控制台 → 安全组 → 确保开放 80 和 443 端口
   - 本地防火墙：
     ```bash
     ufw status  # 或 firewall-cmd --list-all
     ```

5. **检查 Caddy 日志**
   ```bash
   journalctl -u caddy -n 50
   ```

---

## Q3: HTTPS 证书申请失败

**问题**：Caddy 日志显示证书申请失败

**原因**：域名开启了 CDN 代理（如 Cloudflare 的橙色云朵）

**解决**：
1. 登录 Cloudflare 或其他 CDN 控制台
2. **临时关闭** CDN 代理（灰色云朵）
3. 等待 DNS 生效
4. 重启 Caddy：
   ```bash
   systemctl restart caddy
   ```
5. 证书申请成功后，可以重新开启 CDN

**注意**：如果必须使用 CDN，需要在 CDN 端配置 SSL 证书，或者使用 CDN 提供的源站证书。

---

## Q4: 机场订阅节点数为 0

**问题**：添加机场订阅后显示 0 个节点

**排查步骤**：

1. **检查订阅链接是否有效**
   - 在浏览器中直接访问订阅链接
   - 如果返回错误或空内容，联系机场获取新链接

2. **切换 User-Agent**
   - 编辑订阅 → 修改 User-Agent
   - 推荐尝试：Clash、Quantumult X、Shadowrocket

3. **检查订阅是否过期**
   - 登录机场官网查看订阅状态
   - 是否还有剩余流量

4. **查看 Sub-Store 日志**
   ```bash
   docker logs sub-store --tail 50
   ```

---

## Q5: 客户端报错

**问题**：导入订阅后客户端无法使用

**常见原因**：

1. **格式不匹配**
   - Clash 使用 Clash 格式
   - Sing-Box 使用 Sing-Box 格式
   - 不要混用

2. **订阅链接过期**
   - 重新从 Sub-Store 获取最新链接

3. **客户端版本过旧**
   - 更新客户端到最新版本

4. **节点不可用**
   - 在 Sub-Store 中测试节点延迟
   - 删除不可用节点

---

## Q6: 数据会丢失吗？

**问题**：担心 Docker 更新或重启后数据丢失

**回答**：不会。Sub-Store 使用 Docker Volume 挂载数据目录：

```yaml
volumes:
  - /opt/sub-store/data:/opt/app/data
```

数据存储在宿主机的 `/opt/sub-store/data` 目录，与容器生命周期无关。

**备份建议**：
```bash
substore
# 选择 7) 备份数据
```

---

## Q7: 端口被占用

**问题**：安装时提示端口 80/443 被占用

**排查**：
```bash
# 查看占用端口的进程
ss -tlnp 'sport = :80 or sport = :443'
```

**常见情况**：

1. **Nginx 占用**
   ```bash
   systemctl stop nginx
   systemctl disable nginx
   ```

2. **Apache 占用**
   ```bash
   systemctl stop apache2
   systemctl disable apache2
   ```

3. **其他进程占用**
   ```bash
   # 找到 PID
   lsof -i :80
   # 停止进程
   kill <PID>
   ```

4. **旧的 Docker 容器占用**
   ```bash
   docker ps -a | grep -E ':80|:443'
   docker stop <container>
   docker rm <container>
   ```

---

## Q8: Docker 安装失败

**问题**：脚本无法安装 Docker

**解决方法**：

1. **手动安装 Docker**
   ```bash
   curl -fsSL https://get.docker.com | sh
   ```

2. **使用国内镜像（中国大陆）**
   ```bash
   curl -fsSL https://get.docker.com | sh -s docker --mirror Aliyun
   ```

3. **使用包管理器安装**
   ```bash
   # Ubuntu/Debian
   apt update && apt install -y docker.io

   # CentOS/RHEL
   yum install -y docker
   ```

4. **检查系统版本**
   - Docker 需要较新的 Linux 内核
   - 建议使用 Ubuntu 20.04+ / Debian 11+ / CentOS 8+

---

## Q9: 如何迁移到新服务器？

**步骤**：

1. **在旧服务器备份**
   ```bash
   substore
   # 选择 7) 备份数据
   ```

2. **传输备份文件到新服务器**
   ```bash
   scp /opt/sub-store-backup-*.tar.gz user@new-server:/tmp/
   ```

3. **在新服务器安装**
   ```bash
   # 确保域名 A 记录已指向新服务器 IP
   curl -fsSL https://raw.githubusercontent.com/your-username/sub-store-deploy/main/install.sh | bash
   ```

4. **还原数据**
   ```bash
   substore
   # 选择 8) 还原数据
   # 输入备份文件路径：/tmp/sub-store-backup-*.tar.gz
   ```

5. **验证**
   - 浏览器访问新地址
   - 检查订阅和节点是否正常

---

## Q10: 如何修改域名？

**步骤**：

1. **修改配置文件**
   ```bash
   nano /opt/sub-store/config.env
   # 修改 DOMAIN="new-domain.com"
   ```

2. **更新 Caddyfile**
   ```bash
   nano /etc/caddy/Caddyfile
   # 修改第一行为新域名
   ```

3. **重启服务**
   ```bash
   systemctl restart caddy
   docker restart sub-store
   ```

4. **更新客户端订阅链接**
   - 新的订阅链接地址会变化
   - 需要在所有客户端更新订阅

**注意**：确保新域名的 A 记录已指向服务器 IP，且未开启 CDN 代理。

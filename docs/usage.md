# Sub-Store 使用教程

## 1. 打开管理界面

在浏览器中访问安装脚本输出的地址：

```
https://your-domain.com/your-secret-path
```

首次打开会看到 Sub-Store 的主界面，包含订阅管理、节点管理等功能。

## 2. 添加机场订阅

### 步骤

1. 点击左侧菜单 **订阅**
2. 点击右上角 **+** 按钮
3. 选择 **远程订阅**
4. 填写信息：
   - **别名**：给订阅起个名字（如"机场A"）
   - **链接**：粘贴机场提供的订阅链接
   - **User-Agent**：选择合适的 UA（推荐使用 Clash 或 Quantumult X）
5. 点击 **保存**
6. 点击订阅条目，然后点击 **刷新** 按钮
7. 确认节点数 > 0

### 注意事项

- 如果节点数为 0，尝试切换不同的 User-Agent
- 部分机场需要定期更新订阅链接
- 订阅链接可能有有效期限制

## 3. 添加自建节点

### 步骤

1. 点击左侧菜单 **订阅**
2. 点击右上角 **+** 按钮
3. 选择 **本地订阅**
4. 在内容框中粘贴节点链接，每行一个

### 支持的协议格式

```
vless://uuid@server:port?type=tcp&security=tls#节点名
vmess://base64json@server:port#节点名
trojan://password@server:port?security=tls#节点名
ss://base64method:password@server:port#节点名
```

### 从 V2RayN 导出

1. 打开 V2RayN
2. 选中节点 → 复制选中节点到剪贴板（批量导出）
3. 粘贴到 Sub-Store 的本地订阅内容框中

## 4. 创建组合订阅

组合订阅将多个订阅源合并成一条链接。

### 步骤

1. 点击左侧菜单 **组合订阅**
2. 点击 **+** 创建新的组合订阅
3. 输入名称
4. **全选** 所有订阅源
5. 点击 **保存**

### 节点过滤（可选）

在组合订阅中可以设置过滤规则：

- **包含**：只保留匹配的节点
- **排除**：排除匹配的节点
- 使用正则表达式

示例：
```
# 只保留香港和日本节点
🇭🇰|🇯🇵|香港|日本|HK|JP

# 排除过期和故障节点
过期|故障|剩余|官网
```

## 5. 获取订阅链接

### 步骤

1. 点击组合订阅条目
2. 页面会显示所有支持的客户端格式链接
3. 复制对应客户端的链接

### 支持的客户端格式

| 客户端 | 格式 | 平台 |
|--------|------|------|
| Clash | YAML | 全平台 |
| Clash Verge | YAML | Windows/macOS/Linux |
| Mihomo | YAML | 全平台 |
| Sing-Box | JSON | 全平台 |
| Surge | Surge Profile | macOS/iOS |
| Loon | Loon Profile | iOS |
| Quantumult X | URI | iOS |
| Stash | YAML | iOS/macOS |
| V2RayN | Base64 | Windows |
| Shadowrocket | URI | iOS |

## 6. 批量过滤节点

使用 JavaScript 脚本进行高级过滤：

### 按名称过滤

```javascript
// 只保留包含 "香港" 的节点
return name.includes("香港");
```

### 按延迟过滤

```javascript
// 排除延迟超过 500ms 的节点
return node.tfo === undefined || node.tfo < 500;
```

### 按节点类型过滤

```javascript
// 只保留 VLESS 和 Trojan 节点
return ["vless", "trojan"].includes(node.type);
```

## 7. 批量重命名

使用 JavaScript 脚本批量修改节点名称：

### 添加前缀

```javascript
return "【Premium】" + name;
```

### 替换文字

```javascript
return name.replace(/香港/g, "HK");
```

### 添加序号

```javascript
return `${index + 1}. ${name}`;
```

### 删除特定字符

```javascript
return name.replace(/[\[\]()（）]/g, "");
```

## 8. 定时更新订阅

通过环境变量 `SUB_STORE_CRON` 设置定时更新：

### 在 docker-compose.yml 中添加

```yaml
environment:
  - SUB_STORE_CRON=0 3 * * *  # 每天凌晨 3 点更新
```

### Cron 表达式示例

| 表达式 | 含义 |
|--------|------|
| `0 * * * *` | 每小时整点 |
| `0 */6 * * *` | 每 6 小时 |
| `0 3 * * *` | 每天凌晨 3 点 |
| `0 3 * * 1` | 每周一凌晨 3 点 |

修改后需要重启容器：

```bash
substore
# 选择 3) 重启 Sub-Store
```

## 9. 数据备份与还原

### 备份

```bash
substore
# 选择 7) 备份数据
```

备份文件保存在 `/opt/sub-store-backup-YYYYMMDDHHmmss.tar.gz`

### 还原

```bash
substore
# 选择 8) 还原数据
# 选择备份文件编号
```

### 自动备份（可选）

添加 crontab 定时备份：

```bash
crontab -e
# 添加以下行（每天凌晨 4 点备份）
0 4 * * * tar czf /opt/sub-store-backup-$(date +\%Y\%m\%d\%H\%M\%S).tar.gz -C /opt/sub-store/data .
```

## 10. 高级配置

### 修改环境变量

编辑 `/opt/sub-store/docker-compose.yml`，在 `environment` 部分添加：

```yaml
environment:
  # 订阅更新 Cron
  - SUB_STORE_CRON=0 3 * * *
  # 时区
  - TZ=Asia/Shanghai
  # 后端路径（已有）
  - SUB_STORE_BACKEND_PATH=${SECRET_PATH}
  - SUB_STORE_FRONTEND_BACKEND_PATH=${SECRET_PATH}
```

修改后重启：

```bash
cd /opt/sub-store && docker compose up -d
```

### 查看容器日志

```bash
substore
# 选择 2) 查看日志
```

或直接使用 Docker 命令：

```bash
docker logs sub-store --tail 100 -f
```

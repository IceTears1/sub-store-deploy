# 客户端配置指南

## Clash Verge / Clash Verge Rev

1. 打开 Clash Verge
2. 点击 **订阅** → **新建**
3. 粘贴从 Sub-Store 获取的 Clash 格式链接
4. 点击 **导入**
5. 选择刚导入的订阅，点击 **使用**
6. 在 **代理** 页面选择节点

## Mihomo (Clash.Meta)

配置文件示例（`~/.config/mihomo/config.yaml`）：

```yaml
mixed-port: 7890
allow-lan: true
mode: rule
log-level: info

proxy-providers:
  sub-store:
    type: http
    url: "https://your-domain.com/your-secret-path?target=Clash"
    interval: 3600
    path: ./providers/sub-store.yaml
    health-check:
      enable: true
      interval: 600
      url: http://www.gstatic.com/generate_204

proxy-groups:
  - name: Proxy
    type: select
    use:
      - sub-store

rules:
  - GEOIP,CN,DIRECT
  - MATCH,Proxy
```

## Sing-Box

配置文件示例（`~/.config/sing-box/config.json`）：

```json
{
  "log": {
    "level": "info"
  },
  "inbounds": [
    {
      "type": "mixed",
      "listen": "127.0.0.1",
      "listen_port": 7890
    }
  ],
  "outbounds": [
    {
      "type": "selector",
      "tag": "proxy",
      "outbounds": [],
      "url": "https://your-domain.com/your-secret-path?target=SingBox",
      "url_interval": "1h"
    },
    {
      "type": "direct",
      "tag": "direct"
    }
  ],
  "route": {
    "rules": [
      {
        "ip_is_private": true,
        "outbound": "direct"
      }
    ],
    "final": "proxy"
  }
}
```

## V2RayN (Windows)

1. 下载并安装 [V2RayN](https://github.com/2dust/v2rayN/releases)
2. 打开 V2RayN
3. 右键托盘图标 → **订阅** → **订阅设置**
4. 点击 **添加**
5. 在 **地址(url)** 粘贴从 Sub-Store 获取的 V2RayN 格式链接
6. 点击 **确定**
7. 右键托盘图标 → **订阅** → **更新订阅**
8. 选择节点使用

## V2RayNG (Android)

1. 下载安装 [V2RayNG](https://github.com/2dust/v2rayNG/releases)
2. 打开 V2RayNG
3. 点击右上角 **+** → **订阅设置**
4. 点击 **+** 添加订阅
5. 在 **地址(url)** 粘贴链接
6. 点击 **✓** 保存
7. 返回主界面，下拉刷新
8. 选择节点，点击底部 **▶** 连接

## Shadowrocket (iOS)

1. 在 App Store 下载 Shadowrocket（需要外区 Apple ID）
2. 打开 Shadowrocket
3. 点击右上角 **+**
4. 类型选择 **Subscribe**
5. 在 URL 粘贴从 Sub-Store 获取的 Shadowrocket 格式链接
6. 备注填写名称（如 Sub-Store）
7. 点击 **完成**
8. 选择节点，打开连接开关

## Surge (macOS/iOS)

1. 打开 Surge
2. 进入 **首页** → **代理** → **策略组**
3. 点击 **外部代理列表**
4. 点击 **+** 添加
5. 粘贴从 Sub-Store 获取的 Surge 格式链接
6. 点击 **完成**
7. 等待节点加载完成

## Quantumult X (iOS)

1. 在 App Store 下载 Quantumult X
2. 打开 Quantumult X
3. 点击右下角 **风车** 图标
4. 点击 **订阅** → **引用**
5. 点击 **+** 添加
6. 粘贴从 Sub-Store 获取的 Quantumult X 格式链接
7. 点击 **✓** 保存
8. 下拉刷新订阅

## Loon (iOS)

1. 在 App Store 下载 Loon
2. 打开 Loon
3. 点击下方 **配置** → **订阅**
4. 点击右上角 **+**
5. 粘贴从 Sub-Store 获取的 Loon 格式链接
6. 点击 **保存**
7. 返回主界面，点击 **连接**

## OpenClash (OpenWrt)

1. 登录 OpenWrt 管理界面
2. 进入 **服务** → **OpenClash**
3. 点击 **配置文件订阅**
4. 点击 **添加**
5. 填写信息：
   - **订阅名称**：Sub-Store
   - **订阅地址**：粘贴从 Sub-Store 获取的 Clash 格式链接
6. 点击 **保存配置**
7. 点击 **更新配置**
8. 在 **运行状态** 中确认运行正常

**注意**：OpenClash 需要 Clash 格式的订阅链接。如果节点不显示，尝试在 Sub-Store 中切换不同的 Clash 内核格式（Clash / Clash.Meta / Mihomo）。

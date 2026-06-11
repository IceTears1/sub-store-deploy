#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Sub-Store SSL 证书续期检查脚本
# Caddy 会自动续期，此脚本仅做验证和告警
# 建议 crontab：0 3 * * 1 /opt/sub-store/extras/ssl-renew.sh
# ============================================================

CONFIG_FILE="/opt/sub-store/config.env"

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 错误：配置文件不存在"
    exit 1
fi

# shellcheck source=/dev/null
. "$CONFIG_FILE"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] 开始 SSL 证书检查..."

# 获取证书过期时间
cert_info=$(echo | openssl s_client -servername "$DOMAIN" -connect "$DOMAIN":443 2>/dev/null \
    | openssl x509 -noout -enddate 2>/dev/null) || true

if [[ -z "$cert_info" ]]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 错误：无法获取证书信息"
    exit 1
fi

# 提取过期日期
expire_date=$(echo "$cert_info" | cut -d= -f2)

# 计算剩余天数
expire_epoch=$(date -d "$expire_date" +%s 2>/dev/null) || {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 错误：无法解析证书过期时间"
    exit 1
}
now_epoch=$(date +%s)
days_left=$(( (expire_epoch - now_epoch) / 86400 ))

echo "[$(date '+%Y-%m-%d %H:%M:%S')] 证书过期时间：$expire_date"
echo "[$(date '+%Y-%m-%d %H:%M:%S')] 剩余天数：$days_left 天"

if (( days_left < 7 )); then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 警告：证书将在 $days_left 天后过期！"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 正在重启 Caddy 触发续期..."
    systemctl restart caddy
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Caddy 已重启，请稍后验证证书是否续期成功"
elif (( days_left < 30 )); then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 提示：证书将在 $days_left 天后过期"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Caddy 会在过期前自动续期，无需手动操作"
else
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 正常：证书有效期充足（$days_left 天）"
fi

echo "[$(date '+%Y-%m-%d %H:%M:%S')] SSL 证书检查完成"

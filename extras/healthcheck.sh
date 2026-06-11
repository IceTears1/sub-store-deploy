#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Sub-Store 健康检查脚本
# 建议配合 crontab 使用：*/5 * * * * /opt/sub-store/extras/healthcheck.sh >> /var/log/substore-health.log 2>&1
# ============================================================

CONFIG_FILE="/opt/sub-store/config.env"
LOG_FILE="/var/log/substore-health.log"
MAX_LOG_SIZE=10485760  # 10MB

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] 错误：配置文件不存在"
    exit 1
fi

# shellcheck source=/dev/null
. "$CONFIG_FILE"

# 日志轮转
if [[ -f "$LOG_FILE" ]]; then
    log_size=$(wc -c < "$LOG_FILE")
    if (( log_size > MAX_LOG_SIZE )); then
        mv "$LOG_FILE" "${LOG_FILE}.old"
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] 日志已轮转"
    fi
fi

# 检查容器状态
check_container() {
    if ! docker ps --format '{{.Names}}' | grep -q '^sub-store$'; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] 警告：Sub-Store 容器未运行，正在重启..."
        cd "$INSTALL_DIR" && docker compose up -d
        return 1
    fi
    return 0
}

# 检查本地 HTTP
check_local_http() {
    local status_code
    status_code=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:${SUB_STORE_PORT}${SECRET_PATH}" 2>/dev/null) || true
    if [[ ! "$status_code" =~ ^(200|301|302|304)$ ]]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] 警告：本地 HTTP 检查失败（状态码：$status_code）"
        return 1
    fi
    return 0
}

# 检查 Caddy 服务
check_caddy() {
    if ! systemctl is-active --quiet caddy; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] 警告：Caddy 服务未运行，正在重启..."
        systemctl restart caddy
        return 1
    fi
    return 0
}

# 检查 HTTPS 访问
check_https() {
    local status_code
    status_code=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 10 "https://${DOMAIN}${SECRET_PATH}" 2>/dev/null) || true
    if [[ ! "$status_code" =~ ^(200|301|302|304)$ ]]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] 警告：HTTPS 访问失败（状态码：$status_code）"
        return 1
    fi
    return 0
}

# 执行所有检查
echo "[$(date '+%Y-%m-%d %H:%M:%S')] 开始健康检查..."

check_container
check_local_http
check_caddy
check_https

echo "[$(date '+%Y-%m-%d %H:%M:%S')] 健康检查完成"

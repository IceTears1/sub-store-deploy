#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Sub-Store Deploy — 一键卸载脚本
# ============================================================

RED='\e[31m'
GREEN='\e[32m'
YELLOW='\e[33m'
NC='\e[0m'

info()  { printf "${GREEN}✓ %s${NC}\n" "$*"; }
warn()  { printf "${YELLOW}! %s${NC}\n" "$*"; }
error() { printf "${RED}✗ %s${NC}\n" "$*" >&2; }

CONFIG_FILE="/opt/sub-store/config.env"
PKG=""

# --------------- 检查 root 权限 ---------------
if [[ "$(id -u)" -ne 0 ]]; then
    error "请使用 root 用户运行此脚本"
    echo "  sudo bash uninstall.sh"
    exit 1
fi

# --------------- 读取配置 ---------------
if [[ -f "$CONFIG_FILE" ]]; then
    # shellcheck source=/dev/null
    . "$CONFIG_FILE"
    PKG="${PKG:-apt}"
    info "已加载配置文件"
else
    warn "配置文件不存在，将使用默认设置"
    PKG="apt"
fi

# --------------- 显示即将删除的内容 ---------------
echo ""
echo "╔══════════════════════════════════════════════╗"
echo "║         即将卸载以下内容：                    ║"
echo "╠══════════════════════════════════════════════╣"
echo "║  - Sub-Store Docker 容器和镜像                ║"
echo "║  - Caddy 反向代理                             ║"
echo "║  - 配置文件：/opt/sub-store/                  ║"
echo "║  - Caddy 配置：/etc/caddy/                    ║"
echo "║  - Caddy 日志：/var/log/caddy/                ║"
echo "║  - 管理命令：/usr/local/bin/substore          ║"
echo "║  - 备份文件：/opt/sub-store-backup-*.tar.gz   ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

# --------------- 确认卸载 ---------------
read -rp "请输入 YES 确认卸载（区分大小写）：" confirm
if [[ "$confirm" != "YES" ]]; then
    echo "已取消卸载"
    exit 0
fi

echo ""
warn "开始卸载..."

# --------------- 停止并删除容器 ---------------
if docker ps -a --format '{{.Names}}' | grep -q '^sub-store$'; then
    docker stop sub-store &>/dev/null || true
    docker rm sub-store &>/dev/null || true
    info "已删除 Sub-Store 容器"
else
    info "Sub-Store 容器不存在，跳过"
fi

# --------------- 删除镜像 ---------------
if docker images --format '{{.Repository}}:{{.Tag}}' | grep -q 'xream/sub-store:latest'; then
    docker rmi xream/sub-store:latest &>/dev/null || true
    info "已删除 Sub-Store 镜像"
else
    info "Sub-Store 镜像不存在，跳过"
fi

# --------------- 停止并卸载 Caddy ---------------
if systemctl is-active --quiet caddy 2>/dev/null; then
    systemctl stop caddy &>/dev/null || true
    info "已停止 Caddy 服务"
fi

if systemctl is-enabled --quiet caddy 2>/dev/null; then
    systemctl disable caddy &>/dev/null || true
    info "已禁用 Caddy 服务"
fi

if command -v caddy &>/dev/null; then
    case "$PKG" in
        apt)
            apt remove -y caddy &>/dev/null || true
            apt purge -y caddy &>/dev/null || true
            ;;
        yum|dnf)
            $PKG remove -y caddy &>/dev/null || true
            ;;
    esac
    info "已卸载 Caddy"
else
    info "Caddy 未安装，跳过"
fi

# --------------- 删除文件 ---------------
local_dirs=(
    "/opt/sub-store"
    "/etc/caddy"
    "/var/log/caddy"
)

for dir in "${local_dirs[@]}"; do
    if [[ -d "$dir" ]]; then
        rm -rf "$dir"
        info "已删除目录：$dir"
    fi
done

if [[ -f /usr/local/bin/substore ]]; then
    rm -f /usr/local/bin/substore
    info "已删除管理命令：/usr/local/bin/substore"
fi

# 删除备份文件
backup_files=(/opt/sub-store-backup-*.tar.gz)
if [[ -e "${backup_files[0]}" ]]; then
    rm -f /opt/sub-store-backup-*.tar.gz
    info "已删除备份文件"
fi

# --------------- 清理 Docker 悬空镜像 ---------------
docker image prune -f &>/dev/null || true

# --------------- 完成 ---------------
echo ""
echo "╔══════════════════════════════════════════════╗"
echo "║                                               ║"
echo "║   Sub-Store 已完全卸载                        ║"
echo "║                                               ║"
echo "║   如需重新安装，请运行：                      ║"
echo "║   curl -fsSL https://raw.githubusercontent.com/your-username/sub-store-deploy/main/install.sh | bash ║"
echo "║                                               ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

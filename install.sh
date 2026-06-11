#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Sub-Store Deploy — 一键安装脚本
# 版本：1.0.0
# 仓库：https://github.com/your-username/sub-store-deploy
# ============================================================

VERSION="1.0.0"

# --------------- 颜色与输出函数 ---------------

info()  { printf "\e[32m✓ %s\e[0m\n" "$*"; }
warn()  { printf "\e[33m! %s\e[0m\n" "$*"; }
error() { printf "\e[31m✗ %s\e[0m\n" "$*" >&2; }
step()  { printf "\e[36m\n──────────────────────────────────────────────\e[0m\n"; printf "\e[36m  %s\e[0m\n" "$*"; printf "\e[36m──────────────────────────────────────────────\e[0m\n\n"; }

confirm() {
    local prompt="${1:-确认继续？}"
    local reply
    read -rp "$(printf '\e[33m%s [Y/n] \e[0m' "$prompt")" reply
    reply="${reply:-Y}"
    [[ "$reply" =~ ^[Yy]$ ]] || { error "用户取消操作"; exit 1; }
}

# --------------- 安装路径常量 ---------------

INSTALL_DIR="/opt/sub-store"
CONFIG_FILE="${INSTALL_DIR}/config.env"
COMPOSE_FILE="${INSTALL_DIR}/docker-compose.yml"
CADDY_FILE="/etc/caddy/Caddyfile"

# --------------- 全局变量（在 get_config 中赋值） ---------------

DOMAIN=""
EMAIL=""
SUB_STORE_PORT=""
SECRET_PATH=""
DATA_DIR="${INSTALL_DIR}/data"
PKG=""

# ============================================================
# 步骤 1：检查 root 权限
# ============================================================
check_root() {
    step "步骤 1/14：检查 root 权限"
    if [[ "$(id -u)" -ne 0 ]]; then
        error "请使用 root 用户运行此脚本"
        echo "  方法一：sudo -i"
        echo "  方法二：sudo bash install.sh"
        exit 1
    fi
    info "当前以 root 身份运行"
}

# ============================================================
# 步骤 2：检测系统
# ============================================================
detect_system() {
    step "步骤 2/14：检测系统环境"

    if [[ ! -f /etc/os-release ]]; then
        error "无法检测系统类型（/etc/os-release 不存在）"
        exit 1
    fi

    # shellcheck source=/dev/null
    . /etc/os-release
    local os_id="${ID:-unknown}"
    local os_name="${PRETTY_NAME:-$os_id}"

    case "$os_id" in
        ubuntu|debian|linuxmint|pop)
            PKG="apt"
            ;;
        centos|rhel|rocky|almalinux|fedora)
            if command -v dnf &>/dev/null; then
                PKG="dnf"
            else
                PKG="yum"
            fi
            ;;
        *)
            warn "未识别的系统 $os_id，默认使用 apt"
            PKG="apt"
            ;;
    esac

    info "系统：$os_name"
    info "包管理器：$PKG"
}

# ============================================================
# 步骤 3：交互式获取配置
# ============================================================
get_config() {
    step "步骤 3/14：获取配置信息"

    # --- 域名 ---
    while true; do
        read -rp "请输入域名（例如 sub.example.com）：" DOMAIN
        if [[ -z "$DOMAIN" ]]; then
            error "域名不能为空"
        elif [[ "$DOMAIN" =~ ^[a-zA-Z0-9]([a-zA-Z0-9\-]*\.)+[a-zA-Z]{2,}$ ]]; then
            break
        else
            error "域名格式不正确，请重新输入"
        fi
    done

    # --- 邮箱 ---
    while true; do
        read -rp "请输入邮箱（用于 HTTPS 证书申请）：" EMAIL
        if [[ "$EMAIL" =~ ^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$ ]]; then
            break
        else
            error "邮箱格式不正确，请重新输入"
        fi
    done

    # --- 端口 ---
    local port_input
    read -rp "请输入 Sub-Store 内部端口（默认 3001）：" port_input
    port_input="${port_input:-3001}"
    if [[ "$port_input" =~ ^[0-9]+$ ]] && (( port_input >= 1 && port_input <= 65535 )); then
        SUB_STORE_PORT="$port_input"
    else
        warn "端口不合法，已回退到默认值 3001"
        SUB_STORE_PORT="3001"
    fi

    # --- API 密钥路径 ---
    read -rp "请输入 API 密钥路径（留空则自动生成）：" SECRET_PATH
    if [[ -z "$SECRET_PATH" ]]; then
        SECRET_PATH="/$(openssl rand -hex 16 2>/dev/null || head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')"
        info "已自动生成密钥路径：$SECRET_PATH"
    else
        # 确保以 / 开头
        [[ "$SECRET_PATH" == /* ]] || SECRET_PATH="/$SECRET_PATH"
    fi

    # --- 确认 ---
    echo ""
    echo "  域名：      $DOMAIN"
    echo "  邮箱：      $EMAIL"
    echo "  端口：      $SUB_STORE_PORT"
    echo "  密钥路径：  $SECRET_PATH"
    echo "  数据目录：  $DATA_DIR"
    echo ""
    confirm "确认以上配置？"
}

# ============================================================
# 步骤 4：安装基础依赖
# ============================================================
install_base_deps() {
    step "步骤 4/14：安装基础依赖"

    case "$PKG" in
        apt)
            apt update -y &>/dev/null
            apt install -y curl wget gnupg2 ca-certificates lsb-release apt-transport-https dnsutils &>/dev/null
            ;;
        yum|dnf)
            $PKG install -y curl wget gnupg2 ca-certificates bind-utils &>/dev/null
            ;;
    esac

    info "基础依赖安装完成"
}

# ============================================================
# 步骤 5：检查 DNS 解析
# ============================================================
check_dns() {
    step "步骤 5/14：检查 DNS 解析"

    # 获取服务器公网 IP
    local server_ip=""
    local ip_services=("https://api.ipify.org" "https://ifconfig.me" "https://ip.sb" "https://ipinfo.io/ip")

    for svc in "${ip_services[@]}"; do
        server_ip=$(curl -s -4 --connect-timeout 5 "$svc" 2>/dev/null) || true
        if [[ -n "$server_ip" ]] && [[ "$server_ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
            break
        fi
        server_ip=""
    done

    if [[ -z "$server_ip" ]]; then
        warn "无法获取服务器公网 IP，跳过 DNS 检查"
        return 0
    fi

    info "服务器公网 IP：$server_ip"

    # 查询域名 IP
    local domain_ip=""
    if command -v dig &>/dev/null; then
        domain_ip=$(dig +short "$DOMAIN" @8.8.8.8 2>/dev/null | grep -E '^[0-9]+\.' | head -1) || true
    fi
    if [[ -z "$domain_ip" ]] && command -v nslookup &>/dev/null; then
        domain_ip=$(nslookup "$DOMAIN" 8.8.8.8 2>/dev/null | awk '/^Address: / {print $2; exit}') || true
    fi
    if [[ -z "$domain_ip" ]] && command -v host &>/dev/null; then
        domain_ip=$(host "$DOMAIN" 8.8.8.8 2>/dev/null | awk '/has address/ {print $NF; exit}') || true
    fi

    if [[ -z "$domain_ip" ]]; then
        warn "无法解析域名 $DOMAIN，跳过 DNS 检查"
        warn "请确保域名已添加 A 记录指向 $server_ip"
        return 0
    fi

    if [[ "$domain_ip" == "$server_ip" ]]; then
        info "DNS 解析正确：$DOMAIN → $domain_ip"
    else
        warn "DNS 解析不匹配！"
        echo ""
        echo "  域名 $DOMAIN 当前解析到：$domain_ip"
        echo "  服务器公网 IP：          $server_ip"
        echo ""
        echo "  请在域名服务商处添加以下 A 记录："
        echo "  ┌────────────────┬──────┬────────────────┐"
        echo "  │ 主机记录       │ 类型 │ 记录值         │"
        echo "  ├────────────────┼──────┼────────────────┤"
        echo "  │ $(printf '%-14s' "${DOMAIN%%.*}") │ A    │ $(printf '%-16s' "$server_ip") │"
        echo "  └────────────────┴──────┴────────────────┘"
        echo ""
        confirm "已完成 DNS 设置，继续安装？"

        info "等待 5 秒后重新检查..."
        sleep 5

        domain_ip=$(dig +short "$DOMAIN" @8.8.8.8 2>/dev/null | grep -E '^[0-9]+\.' | head -1) || true
        if [[ "$domain_ip" == "$server_ip" ]]; then
            info "DNS 解析已生效"
        else
            warn "DNS 尚未生效，继续安装（HTTPS 证书申请可能失败）"
        fi
    fi
}

# ============================================================
# 步骤 6：安装 Docker
# ============================================================
install_docker() {
    step "步骤 6/14：安装 Docker"

    if command -v docker &>/dev/null; then
        info "Docker 已安装：$(docker --version)"
    else
        info "正在安装 Docker..."
        curl -fsSL https://get.docker.com | sh &>/dev/null
        info "Docker 安装完成：$(docker --version)"
    fi

    # 确保 Docker 服务运行
    if ! systemctl is-active --quiet docker; then
        systemctl start docker
        systemctl enable docker &>/dev/null
        info "Docker 服务已启动"
    else
        info "Docker 服务运行中"
    fi

    # 检查 Docker Compose
    if docker compose version &>/dev/null; then
        info "Docker Compose（plugin）：$(docker compose version --short)"
    elif docker-compose --version &>/dev/null; then
        info "Docker Compose（standalone）：$(docker-compose --version)"
    else
        warn "Docker Compose 未安装，正在安装..."
        case "$PKG" in
            apt)  apt install -y docker-compose-plugin &>/dev/null ;;
            yum|dnf) $PKG install -y docker-compose-plugin &>/dev/null ;;
        esac
        if docker compose version &>/dev/null; then
            info "Docker Compose 安装成功"
        else
            error "Docker Compose 安装失败，请手动安装"
            exit 1
        fi
    fi
}

# ============================================================
# 步骤 7：安装 Caddy
# ============================================================
install_caddy() {
    step "步骤 7/14：安装 Caddy"

    if command -v caddy &>/dev/null; then
        info "Caddy 已安装：$(caddy version)"
        return 0
    fi

    info "正在安装 Caddy..."

    case "$PKG" in
        apt)
            apt install -y debian-keyring debian-archive-keyring apt-transport-https curl gnupg &>/dev/null
            curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' \
                | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg 2>/dev/null
            curl -1sLf "https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt" \
                | tee /etc/apt/sources.list.d/caddy-stable.list &>/dev/null
            apt update -y &>/dev/null
            apt install -y caddy &>/dev/null
            ;;
        yum|dnf)
            $PKG install -y yum-plugin-copr &>/dev/null || true
            $PKG copr enable -y @caddy/caddy &>/dev/null
            $PKG install -y caddy &>/dev/null
            ;;
    esac

    if command -v caddy &>/dev/null; then
        info "Caddy 安装完成：$(caddy version)"
    else
        error "Caddy 安装失败"
        exit 1
    fi
}

# ============================================================
# 步骤 8：部署 Sub-Store
# ============================================================
deploy_substore() {
    step "步骤 8/14：部署 Sub-Store"

    # 创建数据目录
    mkdir -p "$DATA_DIR"

    # 清理旧容器
    if docker ps -a --format '{{.Names}}' | grep -q '^sub-store$'; then
        warn "发现旧容器，正在清理..."
        docker stop sub-store &>/dev/null || true
        docker rm sub-store &>/dev/null || true
    fi

    # 拉取镜像
    info "正在拉取镜像 xream/sub-store:latest ..."
    docker pull xream/sub-store:latest

    # 生成 docker-compose.yml
    cat > "$COMPOSE_FILE" <<YAML
version: '3.8'

services:
  sub-store:
    image: xream/sub-store:latest
    container_name: sub-store
    restart: unless-stopped
    ports:
      - "127.0.0.1:${SUB_STORE_PORT}:3001"
    volumes:
      - ${DATA_DIR}:/opt/app/data
    environment:
      - SUB_STORE_BACKEND_PATH=${SECRET_PATH}
      - SUB_STORE_FRONTEND_BACKEND_PATH=${SECRET_PATH}
      - TZ=Asia/Shanghai
    healthcheck:
      test: ["CMD-SHELL", "wget -q --spider http://127.0.0.1:3001${SECRET_PATH} || exit 1"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 15s
YAML

    info "已生成 docker-compose.yml"

    # 启动容器
    cd "$INSTALL_DIR"
    if docker compose up -d; then
        info "Sub-Store 容器已启动"
    else
        error "Sub-Store 容器启动失败"
        docker compose logs
        exit 1
    fi

    # 等待服务就绪
    info "等待 8 秒让服务初始化..."
    sleep 8

    # 验证容器运行状态
    if docker ps --format '{{.Names}}' | grep -q '^sub-store$'; then
        info "容器 sub-store 运行中"
    else
        error "容器 sub-store 未运行"
        docker logs sub-store 2>&1 | tail -20
        exit 1
    fi

    # 本地健康检查
    info "执行健康检查..."
    local attempt=0
    local max_attempts=6
    while (( attempt < max_attempts )); do
        local status_code
        status_code=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:${SUB_STORE_PORT}${SECRET_PATH}" 2>/dev/null) || true
        if [[ "$status_code" =~ ^(200|301|302|304)$ ]]; then
            info "健康检查通过（HTTP $status_code）"
            return 0
        fi
        attempt=$((attempt + 1))
        if (( attempt < max_attempts )); then
            warn "健康检查未通过（HTTP $status_code），5 秒后重试（$attempt/$max_attempts）..."
            sleep 5
        fi
    done

    warn "健康检查未完全通过，但容器已运行。请稍后手动验证。"
}

# ============================================================
# 步骤 9：配置 Caddy
# ============================================================
configure_caddy() {
    step "步骤 9/14：配置 Caddy 反向代理"

    # 检查并停止占用 80/443 的服务
    local port80_pid
    port80_pid=$(ss -tlnp 'sport = :80' 2>/dev/null | grep -v 'caddy' | grep -oP 'pid=\K[0-9]+' | head -1) || true
    local port443_pid
    port443_pid=$(ss -tlnp 'sport = :443' 2>/dev/null | grep -v 'caddy' | grep -oP 'pid=\K[0-9]+' | head -1) || true

    if [[ -n "$port80_pid" ]] || [[ -n "$port443_pid" ]]; then
        warn "检测到 80/443 端口被占用"
        # 尝试停止常见 Web 服务
        for svc in nginx apache2 httpd; do
            if systemctl is-active --quiet "$svc" 2>/dev/null; then
                warn "正在停止 $svc ..."
                systemctl stop "$svc" &>/dev/null || true
                systemctl disable "$svc" &>/dev/null || true
            fi
        done

        # 再次检查
        port80_pid=$(ss -tlnp 'sport = :80' 2>/dev/null | grep -v 'caddy' | grep -oP 'pid=\K[0-9]+' | head -1) || true
        port443_pid=$(ss -tlnp 'sport = :443' 2>/dev/null | grep -v 'caddy' | grep -oP 'pid=\K[0-9]+' | head -1) || true

        if [[ -n "$port80_pid" ]] || [[ -n "$port443_pid" ]]; then
            error "端口 80/443 仍被占用，请手动停止相关服务后重试"
            ss -tlnp 'sport = :80 or sport = :443' 2>/dev/null
            exit 1
        fi
    fi

    # 生成 Caddyfile
    mkdir -p /etc/caddy
    cat > "$CADDY_FILE" <<EOF
${DOMAIN} {
    tls ${EMAIL}

    header {
        X-Content-Type-Options nosniff
        X-Frame-Options DENY
        Referrer-Policy no-referrer
        -Server
    }

    reverse_proxy 127.0.0.1:${SUB_STORE_PORT} {
        header_up Host {host}
        header_up X-Real-IP {remote_host}
        header_up X-Forwarded-For {remote_host}
        header_up X-Forwarded-Proto {scheme}
    }

    log {
        output file /var/log/caddy/access.log {
            roll_size 10mb
            roll_keep 5
        }
    }
}
EOF

    info "已生成 Caddyfile"

    # 设置日志目录权限
    mkdir -p /var/log/caddy
    chown -R caddy:caddy /var/log/caddy

    # 启动 Caddy
    systemctl daemon-reload
    systemctl enable caddy &>/dev/null
    systemctl restart caddy

    sleep 3

    if systemctl is-active --quiet caddy; then
        info "Caddy 服务运行中"
    else
        error "Caddy 启动失败"
        journalctl -u caddy --no-pager -n 20
        exit 1
    fi
}

# ============================================================
# 步骤 10：配置防火墙
# ============================================================
configure_firewall() {
    step "步骤 10/14：配置防火墙"

    if command -v ufw &>/dev/null; then
        ufw allow 22/tcp &>/dev/null
        ufw allow 80/tcp &>/dev/null
        ufw allow 443/tcp &>/dev/null
        ufw deny "${SUB_STORE_PORT}/tcp" &>/dev/null
        echo "y" | ufw enable &>/dev/null
        info "UFW 防火墙已配置（已开放 22/80/443，已禁止 ${SUB_STORE_PORT} 外部访问）"
    elif command -v firewall-cmd &>/dev/null; then
        firewall-cmd --permanent --add-service=http &>/dev/null
        firewall-cmd --permanent --add-service=https &>/dev/null
        firewall-cmd --reload &>/dev/null
        info "firewalld 防火墙已配置（已开放 HTTP/HTTPS）"
    else
        warn "未检测到防火墙工具（ufw/firewalld）"
        warn "请手动在安全组/云防火墙中开放 80 和 443 端口"
    fi
}

# ============================================================
# 步骤 11：保存配置文件
# ============================================================
save_config() {
    step "步骤 11/14：保存配置文件"

    local access_url="https://${DOMAIN}${SECRET_PATH}"

    cat > "$CONFIG_FILE" <<EOF
# =============================================
# Sub-Store 配置文件
# 生成时间：$(date '+%Y-%m-%d %H:%M:%S')
# =============================================

# 域名
DOMAIN="${DOMAIN}"

# 邮箱
EMAIL="${EMAIL}"

# Sub-Store 内部端口
SUB_STORE_PORT=${SUB_STORE_PORT}

# API 密钥路径
SECRET_PATH="${SECRET_PATH}"

# 数据持久化目录
DATA_DIR="${DATA_DIR}"

# 安装目录
INSTALL_DIR="${INSTALL_DIR}"

# 系统包管理器
PKG="${PKG}"

# 安装脚本版本
INSTALL_VERSION="${VERSION}"

# 访问地址
ACCESS_URL="${access_url}"
EOF

    chmod 600 "$CONFIG_FILE"
    info "配置已保存到 $CONFIG_FILE"
}

# ============================================================
# 步骤 12：安装管理脚本
# ============================================================
install_manage_script() {
    step "步骤 12/14：安装管理工具"

    local script_dir
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

    if [[ -f "${script_dir}/manage.sh" ]]; then
        cp "${script_dir}/manage.sh" "${INSTALL_DIR}/manage.sh"
        chmod +x "${INSTALL_DIR}/manage.sh"
    else
        generate_manage_script
    fi

    # 创建快捷命令
    cat > /usr/local/bin/substore <<'CMD'
#!/usr/bin/env bash
exec bash /opt/sub-store/manage.sh "$@"
CMD
    chmod +x /usr/local/bin/substore

    info "管理工具已安装，使用 substore 命令访问"
}

generate_manage_script() {
    cat > "${INSTALL_DIR}/manage.sh" <<'MANAGER'
#!/usr/bin/env bash
set -euo pipefail

CONFIG_FILE="/opt/sub-store/config.env"

if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "错误：配置文件不存在，请先运行安装脚本"
    exit 1
fi

# shellcheck source=/dev/null
. "$CONFIG_FILE"

show_menu() {
    echo ""
    echo "╔══════════════════════════════════════╗"
    echo "║       Sub-Store 管理工具 v1.0.0      ║"
    echo "╠══════════════════════════════════════╣"
    echo "║  1) 查看状态                          ║"
    echo "║  2) 查看日志                          ║"
    echo "║  3) 重启 Sub-Store                    ║"
    echo "║  4) 更新 Sub-Store                    ║"
    echo "║  5) 重启 Caddy                        ║"
    echo "║  6) 查看配置信息                      ║"
    echo "║  7) 备份数据                          ║"
    echo "║  8) 还原数据                          ║"
    echo "║  9) 卸载全部                          ║"
    echo "║  0) 退出                              ║"
    echo "╚══════════════════════════════════════╝"
    echo ""
}

while true; do
    show_menu
    read -rp "请选择操作 [0-9]: " choice
    case "$choice" in
        1)
            echo "--- Docker 容器 ---"
            docker ps -a --filter "name=sub-store" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null || echo "容器未运行"
            echo ""
            echo "--- Caddy 服务 ---"
            systemctl is-active caddy 2>/dev/null || echo "Caddy 未运行"
            echo ""
            echo "--- 端口监听 ---"
            ss -tlnp "sport = :${SUB_STORE_PORT}" 2>/dev/null || true
            echo ""
            echo "--- HTTPS 检测 ---"
            curl -s -o /dev/null -w "HTTPS 状态码: %{http_code}\n" "https://${DOMAIN}${SECRET_PATH}" 2>/dev/null || echo "HTTPS 访问失败"
            ;;
        2)
            echo "（按 Ctrl+C 退出日志查看）"
            docker logs sub-store --tail 200 -f
            ;;
        3)
            docker restart sub-store && echo "✓ Sub-Store 已重启"
            ;;
        4)
            echo "正在拉取最新镜像..."
            docker pull xream/sub-store:latest
            cd "$INSTALL_DIR" && docker compose up -d
            echo "✓ Sub-Store 已更新"
            ;;
        5)
            systemctl restart caddy && echo "✓ Caddy 已重启"
            ;;
        6)
            echo "--- 配置信息 ---"
            echo "域名：       $DOMAIN"
            echo "邮箱：       $EMAIL"
            echo "端口：       $SUB_STORE_PORT"
            local masked="${SECRET_PATH:0:5}****${SECRET_PATH: -4}"
            echo "密钥路径：   $masked"
            echo "数据目录：   $DATA_DIR"
            echo "访问地址：   https://${DOMAIN}${SECRET_PATH}"
            ;;
        7)
            local backup_file="/opt/sub-store-backup-$(date +%Y%m%d%H%M%S).tar.gz"
            tar czf "$backup_file" -C "$DATA_DIR" .
            echo "✓ 备份已保存：$backup_file"
            ;;
        8)
            echo "--- 可用的备份文件 ---"
            local backups=(/opt/sub-store-backup-*.tar.gz)
            if [[ ! -e "${backups[0]}" ]]; then
                echo "没有找到备份文件"
                continue
            fi
            local i=1
            for f in "${backups[@]}"; do
                echo "  $i) $f"
                i=$((i + 1))
            done
            read -rp "请输入编号或完整路径：" sel
            local restore_file=""
            if [[ "$sel" =~ ^[0-9]+$ ]] && (( sel >= 1 && sel <= ${#backups[@]} )); then
                restore_file="${backups[$((sel - 1))]}"
            elif [[ -f "$sel" ]]; then
                restore_file="$sel"
            else
                echo "无效选择"
                continue
            fi
            echo "即将还原 $restore_file 到 $DATA_DIR"
            read -rp "输入 YES 确认：" yn
            if [[ "$yn" == "YES" ]]; then
                tar xzf "$restore_file" -C "$DATA_DIR"
                docker restart sub-store
                echo "✓ 数据已还原"
            else
                echo "已取消"
            fi
            ;;
        9)
            echo "即将卸载 Sub-Store 全部组件"
            read -rp "输入 YES 确认卸载：" yn
            if [[ "$yn" != "YES" ]]; then
                echo "已取消"
                continue
            fi
            docker stop sub-store 2>/dev/null || true
            docker rm sub-store 2>/dev/null || true
            docker rmi xream/sub-store:latest 2>/dev/null || true
            systemctl stop caddy 2>/dev/null || true
            systemctl disable caddy 2>/dev/null || true
            case "$PKG" in
                apt) apt remove -y caddy &>/dev/null ;;
                yum|dnf) $PKG remove -y caddy &>/dev/null ;;
            esac
            rm -rf "$INSTALL_DIR" /etc/caddy /var/log/caddy /usr/local/bin/substore
            echo "✓ 卸载完成"
            exit 0
            ;;
        0)
            echo "再见！"
            exit 0
            ;;
        *)
            echo "无效选项，请重新选择"
            ;;
    esac
done
MANAGER
    chmod +x "${INSTALL_DIR}/manage.sh"
}

# ============================================================
# 步骤 13：最终验证
# ============================================================
final_verify() {
    step "步骤 13/14：最终验证"

    # 检查容器
    if docker ps --format '{{.Names}}' | grep -q '^sub-store$'; then
        info "Sub-Store 容器：运行中"
    else
        error "Sub-Store 容器：未运行"
    fi

    # 检查 Caddy
    if systemctl is-active --quiet caddy; then
        info "Caddy 服务：运行中"
    else
        error "Caddy 服务：未运行"
    fi

    # 检查本地 HTTP
    local http_code
    http_code=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:${SUB_STORE_PORT}${SECRET_PATH}" 2>/dev/null) || true
    if [[ "$http_code" =~ ^(200|301|302|304)$ ]]; then
        info "本地 HTTP：正常（$http_code）"
    else
        warn "本地 HTTP：异常（$http_code）"
    fi

    # 检查 HTTPS
    local https_code
    https_code=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 15 "https://${DOMAIN}${SECRET_PATH}" 2>/dev/null) || true
    if [[ "$https_code" =~ ^(200|301|302|304)$ ]]; then
        info "HTTPS 访问：正常（$https_code）"
    else
        warn "HTTPS 访问：异常（$https_code）—— 证书可能还在申请中，请稍等几分钟后重试"
    fi
}

# ============================================================
# 步骤 14：输出结果
# ============================================================
print_result() {
    step "步骤 14/14：安装完成"

    local access_url="https://${DOMAIN}${SECRET_PATH}"

    # 保存访问地址
    echo "$access_url" > "${INSTALL_DIR}/.access_url"

    echo ""
    echo "╔═══════════════════════════════════════════════════════════╗"
    echo "║                                                           ║"
    echo "║   Sub-Store 部署成功！                                    ║"
    echo "║                                                           ║"
    echo "╠═══════════════════════════════════════════════════════════╣"
    echo "║                                                           ║"
    printf "║   访问地址：%-45s║\n" "$access_url"
    echo "║                                                           ║"
    echo "╠═══════════════════════════════════════════════════════════╣"
    echo "║                                                           ║"
    echo "║   管理工具：substore                                      ║"
    echo "║   配置文件：/opt/sub-store/config.env                     ║"
    echo "║   数据目录：/opt/sub-store/data                           ║"
    echo "║                                                           ║"
    echo "╠═══════════════════════════════════════════════════════════╣"
    echo "║                                                           ║"
    echo "║   下一步操作：                                            ║"
    echo "║   1. 在浏览器中打开上述地址                               ║"
    echo "║   2. 添加机场订阅或自建节点                               ║"
    echo "║   3. 创建组合订阅并获取订阅链接                           ║"
    echo "║   4. 在客户端中导入订阅链接                               ║"
    echo "║                                                           ║"
    echo "║   文档：https://github.com/your-username/sub-store-deploy ║"
    echo "║                                                           ║"
    echo "╚═══════════════════════════════════════════════════════════╝"
    echo ""
}

# ============================================================
# 主函数
# ============================================================
main() {
    echo ""
    echo "  Sub-Store Deploy v${VERSION}"
    echo "  一键部署 Sub-Store 订阅聚合管理平台"
    echo ""

    check_root
    detect_system
    get_config
    install_base_deps
    check_dns
    install_docker
    install_caddy
    deploy_substore
    configure_caddy
    configure_firewall
    save_config
    install_manage_script
    final_verify
    print_result
}

main "$@"

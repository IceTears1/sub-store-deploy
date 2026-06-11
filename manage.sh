#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Sub-Store Deploy — 管理工具脚本
# ============================================================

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

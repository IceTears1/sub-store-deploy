.PHONY: help install uninstall manage status logs restart update backup compose-validate shellcheck

help: ## 显示帮助信息
	@echo "Sub-Store Deploy 管理命令"
	@echo ""
	@echo "用法：make <command>"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

install: ## 运行一键安装脚本
	@bash install.sh

uninstall: ## 运行一键卸载脚本
	@bash uninstall.sh

manage: ## 运行管理工具
	@bash manage.sh

status: ## 显示 Docker 容器和 Caddy 状态
	@echo "--- Docker 容器 ---"
	@docker ps -a --filter "name=sub-store" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" 2>/dev/null || echo "容器未运行"
	@echo ""
	@echo "--- Caddy 服务 ---"
	@systemctl is-active caddy 2>/dev/null || echo "Caddy 未运行"

logs: ## 查看 Sub-Store 日志
	@docker logs sub-store --tail 100 -f

restart: ## 重启 Sub-Store
	@docker restart sub-store && echo "✓ Sub-Store 已重启"

update: ## 更新 Sub-Store
	@echo "正在拉取最新镜像..."
	@docker pull xream/sub-store:latest
	@cd /opt/sub-store && docker compose up -d
	@echo "✓ Sub-Store 已更新"

backup: ## 备份数据
	@BACKUP_FILE="/opt/sub-store-backup-$$(date +%Y%m%d%H%M%S).tar.gz"; \
	tar czf "$$BACKUP_FILE" -C /opt/sub-store/data . && \
	echo "✓ 备份已保存：$$BACKUP_FILE"

compose-validate: ## 验证 docker-compose.yml
	@SECRET_PATH=/test SUB_STORE_PORT=3001 DATA_DIR=./data docker compose config --quiet && echo "✓ docker-compose.yml 验证通过"

shellcheck: ## Shell 语法检查
	@shellcheck install.sh manage.sh uninstall.sh extras/healthcheck.sh extras/ssl-renew.sh && echo "✓ ShellCheck 检查通过"

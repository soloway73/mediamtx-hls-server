#!/bin/bash
# MediaMTX Installation Script for Linux
# Автоматическая установка и настройка MediaMTX

set -e

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== MediaMTX Installation Script ===${NC}"

# Проверка запуска от root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Пожалуйста, запустите скрипт от root (sudo)$NC"
    exit 1
fi

# Конфигурация
MEDIAMTX_VERSION="1.9.0"
INSTALL_DIR="/opt/mediamtx"
CONFIG_DIR="/etc/mediamtx"
SYSTEMD_DIR="/etc/systemd/system"

# Определение архитектуры
ARCH=$(uname -m)
case $ARCH in
    x86_64) ARCH="amd64" ;;
    aarch64) ARCH="arm64" ;;
    armv7l) ARCH="armv7" ;;
    *) 
        echo -e "${RED}Неподдерживаемая архитектура: $ARCH${NC}"
        exit 1 
        ;;
esac

echo -e "${YELLOW}Архитектура: $ARCH${NC}"

# Создание директорий
echo -e "${GREEN}[1/6] Создание директорий...${NC}"
mkdir -p "$INSTALL_DIR"
mkdir -p "$CONFIG_DIR"
mkdir -p /var/log/mediamtx
mkdir -p /var/lib/mediamtx/recordings

# Загрузка MediaMTX
echo -e "${GREEN}[2/6] Загрузка MediaMTX v$MEDIAMTX_VERSION...${NC}"
cd /tmp
DOWNLOAD_URL="https://github.com/bluenviron/mediamtx/releases/download/v${MEDIAMTX_VERSION}/mediamtx_v${MEDIAMTX_VERSION}_linux_${ARCH}.tar.gz"
echo "Скачивание: $DOWNLOAD_URL"
wget -q --show-progress "$DOWNLOAD_URL" -O mediamtx.tar.gz

# Распаковка
echo -e "${GREEN}[3/6] Распаковка...${NC}"
tar -xzf mediamtx.tar.gz -C "$INSTALL_DIR" --strip-components=1
rm mediamtx.tar.gz

# Копирование конфигурации
echo -e "${GREEN}[4/6] Настройка конфигурации...${NC}"
if [ -f "$CONFIG_DIR/mediamtx.yml" ]; then
    echo -e "${YELLOW}Конфигурация уже существует, создаём резервную копию${NC}"
    cp "$CONFIG_DIR/mediamtx.yml" "$CONFIG_DIR/mediamtx.yml.backup.$(date +%Y%m%d)"
fi

# Копируем нашу конфигурацию из текущей директории
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/mediamtx.yml" ]; then
    cp "$SCRIPT_DIR/mediamtx.yml" "$CONFIG_DIR/mediamtx.yml"
    echo -e "${GREEN}Конфигурация скопирована из $SCRIPT_DIR${NC}"
else
    # Ищем файл конфигурации в распакованной директории (может называться по-разному)
    if [ -f "$INSTALL_DIR/mediamtx.yml" ]; then
        cp "$INSTALL_DIR/mediamtx.yml" "$CONFIG_DIR/mediamtx.yml"
        echo -e "${YELLOW}Используется конфигурация по умолчанию${NC}"
    elif [ -f "$INSTALL_DIR/mediamtx.yml.dist" ]; then
        cp "$INSTALL_DIR/mediamtx.yml.dist" "$CONFIG_DIR/mediamtx.yml"
        echo -e "${YELLOW}Используется конфигурация по умолчанию (.dist)${NC}"
    else
        echo -e "${YELLOW}Файл конфигурации не найден, создаётся минимальная конфигурация${NC}"
        cat > "$CONFIG_DIR/mediamtx.yml" << 'EOF'
# Minimal MediaMTX configuration
rtspAddress: :8554
hlsAddress: :8889
apiAddress: :9997

paths:
  mystream:
    source:
EOF
        echo -e "${GREEN}Минимальная конфигурация создана${NC}"
    fi
fi

# Создание systemd сервиса
echo -e "${GREEN}[5/6] Установка systemd сервиса...${NC}"
cat > "$SYSTEMD_DIR/mediamtx.service" << EOF
[Unit]
Description=MediaMTX RTSP/HLS Media Server
Documentation=https://github.com/bluenviron/mediamtx
After=network.target network-online.target
Wants=network-online.target

[Service]
Type=simple
User=mediamtx
Group=mediamtx
WorkingDirectory=$INSTALL_DIR
ExecStart=$INSTALL_DIR/mediamtx $CONFIG_DIR/mediamtx.yml
Restart=on-failure
RestartSec=10s
StandardOutput=append:/var/log/mediamtx/mediamtx.log
StandardError=append:/var/log/mediamtx/mediamtx.error.log

# Security hardening
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=/var/log/mediamtx /var/lib/mediamtx

[Install]
WantedBy=multi-user.target
EOF

# Создание пользователя
echo -e "${GREEN}[6/6] Создание пользователя mediamtx...${NC}"
if ! id "mediamtx" &>/dev/null; then
    useradd -r -s /bin/false -d "$INSTALL_DIR" mediamtx
fi

# Установка прав
chown -R mediamtx:mediamtx "$INSTALL_DIR"
chown -R mediamtx:mediamtx "$CONFIG_DIR"
chown -R mediamtx:mediamtx /var/log/mediamtx
chown -R mediamtx:mediamtx /var/lib/mediamtx
chmod 755 "$INSTALL_DIR/mediamtx"

# Перезагрузка systemd и запуск сервиса
echo -e "${GREEN}Настройка завершена!${NC}"
systemctl daemon-reload
systemctl enable mediamtx
systemctl start mediamtx

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}MediaMTX успешно установлен!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Полезные команды:${NC}"
echo "  systemctl status mediamtx     - Проверка статуса"
echo "  systemctl stop mediamtx       - Остановить сервис"
echo "  systemctl restart mediamtx    - Перезапустить сервис"
echo "  journalctl -u mediamtx -f     - Просмотр логов"
echo ""
echo -e "${YELLOW}Порты:${NC}"
echo "  RTSP: 8554"
echo "  HLS:  8889"
echo "  API:  9997"
echo ""
echo -e "${YELLOW}HLS поток:${NC}"
echo "  http://YOUR_SERVER_IP:8889/mystream.m3u8"
echo ""

# Проверка статуса
if systemctl is-active --quiet mediamtx; then
    echo -e "${GREEN}✓ Сервис запущен и работает${NC}"
else
    echo -e "${RED}✗ Сервис не запущен. Проверьте логи:${NC}"
    echo "  journalctl -u mediamtx -n 50"
fi

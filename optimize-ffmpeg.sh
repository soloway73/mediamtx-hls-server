#!/bin/bash
# Скрипт оптимизации ffmpeg
# Останавливает тестовый поток и применяет оптимизированные параметры

set -e

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

log "=== Оптимизация ffmpeg ==="

# 1. Останавливаем тестовый поток (экономия ~50% CPU)
log "Остановка ffmpeg-test (тестовый поток)..."
docker stop ffmpeg-test 2>/dev/null || true
docker rm ffmpeg-test 2>/dev/null || true

# 2. Останавливаем текущий ffmpeg-camera
log "Остановка ffmpeg-camera..."
docker stop ffmpeg-camera 2>/dev/null || true
docker rm ffmpeg-camera 2>/dev/null || true

# 3. Запускаем с оптимизированными параметрами
log "Запуск ffmpeg с оптимизированными параметрами..."
cd /path/to/your/nginx-proxy-manager/server

docker compose -f docker-compose-ffmpeg-opt.yml up -d ffmpeg-camera mediamtx

# 4. Ждём запуска
log "Ожидание запуска (10с)..."
sleep 10

# 5. Проверяем статус
log "Проверка статуса..."
docker ps --filter "name=ffmpeg" --format "table {{.Names}}\t{{.Status}}\t{{.CPUPerc}}"

log "=== Готово ==="
log "Ожидаемое снижение нагрузки: с 170% до 50-80%"
log "Для отката: docker compose -f docker-compose.yml up -d mediamtx"

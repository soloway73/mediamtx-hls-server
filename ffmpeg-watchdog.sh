#!/bin/bash
# Watchdog для ffmpeg-camera
# Проверяет наличие потока mystream и перезапускает ffmpeg при проблемах

set -e

FFMPEG_CONTAINER="ffmpeg-camera"
MEDIAMTX_API="http://localhost:9997"
CHECK_INTERVAL=60  # Проверка каждые 60 секунд
MAX_RETRIES=3

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

check_stream() {
    # Проверяем статус потока через API MediaMTX
    # Используем python для надёжного парсинга JSON
    python3 << 'PYEOF'
import sys
import urllib.request
import json
from datetime import datetime

def log(msg):
    ts = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    print(f'[{ts}] {msg}', flush=True)

try:
    with urllib.request.urlopen('http://localhost:9997/v3/paths/list', timeout=5) as resp:
        data = json.loads(resp.read().decode())
    
    for item in data.get('items', []):
        if item.get('name') == 'mystream':
            if item.get('ready') and item.get('online'):
                log('OK: Поток mystream активен')
                sys.exit(0)
            else:
                log(f'ERROR: Поток mystream не активен (ready={item.get("ready")}, online={item.get("online")})')
                sys.exit(1)
    
    log('ERROR: Поток mystream не найден')
    sys.exit(1)
except Exception as e:
    log(f'ERROR: {e}')
    sys.exit(1)
PYEOF
}

restart_ffmpeg() {
    log "Перезапуск ffmpeg-camera..."
    docker restart "$FFMPEG_CONTAINER" 2>/dev/null
    sleep 5
    
    if check_stream; then
        log "SUCCESS: Поток восстановлен"
        return 0
    else
        log "ERROR: Не удалось восстановить поток"
        return 1
    fi
}

# Основной цикл
log "Запуск watchdog (интервал: ${CHECK_INTERVAL}с)"

# Ждём 15 секунд перед первой проверкой - даём ffmpeg время на подключение
log "Ожидание 15с перед первой проверкой..."
sleep 15

retry_count=0
while true; do
    if ! check_stream; then
        retry_count=$((retry_count + 1))
        log "Попытка #$retry_count"

        if [ $retry_count -ge $MAX_RETRIES ]; then
            log "Превышено макс. число попыток ($MAX_RETRIES). Ждём ${CHECK_INTERVAL}s"
            retry_count=0
        fi

        restart_ffmpeg || true
    else
        retry_count=0
    fi

    sleep "$CHECK_INTERVAL"
done

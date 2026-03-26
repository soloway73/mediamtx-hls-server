#!/bin/bash
# API для получения списка записей

# ЗАМЕНИТЕ на ваш путь к хранилищу записей
RECORDINGS_DIR="/path/to/your/recordings"

echo "Content-Type: application/json"
# ЗАМЕНИТЕ на ваш домен или IP
echo "Access-Control-Allow-Origin: http://YOUR_SERVER_IP"
echo ""

# Получаем список файлов
find "$RECORDINGS_DIR" -name "*.mp4" -type f -printf '{"name":"%f","path":"%p","size":%s,"time":"%T@"},\n' 2>/dev/null | \
  sed '$ s/,$//' | \
  awk 'BEGIN{print "{\"recordings\":["} {print} END{print "]}"}'

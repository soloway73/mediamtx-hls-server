#!/bin/bash
# API для получения списка записей
# Фильтрует файлы, которые были изменены менее чем N секунд назад (незавершённая запись)

# Путь к хранилищу записей
RECORDINGS_DIR="/mnt/video_storage/recordings"

# Минимальный возраст файла в секундах (файлы моложе этого возраста исключаются)
# 120 секунд = 2 минуты — достаточно для завершения записи сегмента
MIN_AGE_SECONDS=120

# Получаем текущее время в секундах
CURRENT_TIME=$(date +%s)

echo "Content-Type: application/json"
echo "Access-Control-Allow-Origin: *"
echo ""

# Начинаем JSON
echo '{"recordings":['

first=true

# Находим все .mp4 файлы и фильтруем по времени
find "$RECORDINGS_DIR" -name "*.mp4" -type f -print0 2>/dev/null | while IFS= read -r -d '' file; do
    # Получаем время изменения файла в секундах
    FILE_MTIME=$(stat -c %Y "$file" 2>/dev/null)
    
    if [ -z "$FILE_MTIME" ]; then
        continue
    fi
    
    # Вычисляем возраст файла в секундах
    FILE_AGE=$((CURRENT_TIME - FILE_MTIME))
    
    # Пропускаем файлы, которые были изменены менее чем MIN_AGE_SECONDS назад
    if [ "$FILE_AGE" -lt "$MIN_AGE_SECONDS" ]; then
        continue
    fi
    
    # Получаем размер файла
    FILE_SIZE=$(stat -c %s "$file" 2>/dev/null)
    
    # Получаем относительный путь от RECORDINGS_DIR
    REL_PATH="${file#$RECORDINGS_DIR/}"
    
    # Получаем имя файла
    FILE_NAME=$(basename "$file")
    
    # Получаем дату из имени файла (формат: YYYY-MM-DD_HH-MM-SS.mp4)
    if [[ "$FILE_NAME" =~ ([0-9]{4}-[0-9]{2}-[0-9]{2})_([0-9]{2}-[0-9]{2}-[0-9]{2}) ]]; then
        FILE_DATE="${BASH_REMATCH[1]}"
        FILE_TIME="${BASH_REMATCH[2]}"
    else
        FILE_DATE="unknown"
        FILE_TIME="00-00-00"
    fi
    
    # Добавляем запятую перед каждым элементом, кроме первого
    if [ "$first" = true ]; then
        first=false
    else
        echo ","
    fi
    
    # Выводим JSON-объект
    printf '{"name":"%s","path":"%s","rel_path":"%s","size":%s,"date":"%s","time":"%s","mtime":%s,"age":%s}' \
        "$FILE_NAME" \
        "$file" \
        "$REL_PATH" \
        "$FILE_SIZE" \
        "$FILE_DATE" \
        "$FILE_TIME" \
        "$FILE_MTIME" \
        "$FILE_AGE"
done

# Завершаем JSON
echo ''
echo ']}'

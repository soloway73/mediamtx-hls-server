#!/usr/bin/env python3
"""
API сервер для получения списка записей камер.
Фильтрует файлы, которые были изменены менее чем N секунд назад (незавершённая запись).
Поддерживает пагинацию, сортировку и фильтрацию.
"""

import os
import json
import time
from http.server import HTTPServer, BaseHTTPRequestHandler
from pathlib import Path
from urllib.parse import urlparse, parse_qs

# Путь к хранилищу записей
RECORDINGS_DIR = os.environ.get('RECORDINGS_DIR', '/mnt/video_storage/recordings')

# Минимальный возраст файла в секундах (файлы моложе этого возраста исключаются)
# 120 секунд = 2 минуты — достаточно для завершения записи сегмента
MIN_AGE_SECONDS = int(os.environ.get('MIN_AGE_SECONDS', '120'))

# Порт сервера
PORT = int(os.environ.get('API_PORT', '8083'))

# Настройки пагинации по умолчанию
DEFAULT_PAGE = 1
DEFAULT_PER_PAGE = 50
MAX_PER_PAGE = 100


class RecordingsHandler(BaseHTTPRequestHandler):
    def do_OPTIONS(self):
        """Обработка CORS preflight запросов"""
        self.send_response(204)
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Authorization, Content-Type')
        self.send_header('Access-Control-Max-Age', '1728000')
        self.end_headers()

    def do_GET(self):
        """Возвращает список записей в формате JSON с пагинацией"""
        parsed_path = urlparse(self.path)
        path = parsed_path.path
        query_params = parse_qs(parsed_path.query)

        # Endpoint: /api/recordings/streams или /streams - получить список потоков
        if path == '/api/recordings/streams' or path == '/api/recordings/streams/' or path == '/streams' or path == '/streams/':
            self.handle_streams()
            return

        # Endpoint: /api/recordings - список записей с пагинацией
        self.handle_recordings(query_params)

    def handle_streams(self):
        """Возвращает список уникальных потоков (имен директорий)"""
        recordings_path = Path(RECORDINGS_DIR)
        streams = []

        if recordings_path.exists():
            # Получаем все поддиректории первого уровня
            for item in recordings_path.iterdir():
                if item.is_dir():
                    streams.append(item.name)

        # Сортируем по имени
        streams.sort()

        response_data = {'streams': streams}

        self.send_response(200)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Content-Length', len(json.dumps(response_data)))
        self.end_headers()
        self.wfile.write(json.dumps(response_data).encode('utf-8'))

    def handle_recordings(self, query_params):
        """Возвращает список записей с пагинацией и фильтрацией"""
        # Получаем параметры пагинации
        try:
            page = int(query_params.get('page', [DEFAULT_PAGE])[0])
            per_page = int(query_params.get('per_page', [DEFAULT_PER_PAGE])[0])
        except (ValueError, IndexError):
            page = DEFAULT_PAGE
            per_page = DEFAULT_PER_PAGE

        # Ограничиваем per_page
        per_page = max(1, min(per_page, MAX_PER_PAGE))
        page = max(1, page)

        # Получаем параметры сортировки
        sort_by = query_params.get('sort', ['date'])[0]  # date, name, size
        sort_order = query_params.get('order', ['desc'])[0]  # asc, desc

        # Получаем параметры фильтрации
        filter_date = query_params.get('date', [None])[0]  # YYYY-MM-DD
        filter_date_from = query_params.get('date_from', [None])[0]  # YYYY-MM-DD или YYYY-MM-DD_HH-MM
        filter_date_to = query_params.get('date_to', [None])[0]  # YYYY-MM-DD или YYYY-MM-DD_HH-MM
        filter_stream = query_params.get('stream', [None])[0]  # mystream, mystream2, etc.

        current_time = time.time()
        recordings = []

        # Сканируем директорию записей
        recordings_path = Path(RECORDINGS_DIR)
        if recordings_path.exists():
            for mp4_file in recordings_path.rglob('*.mp4'):
                if mp4_file.is_file():
                    try:
                        mtime = mp4_file.stat().st_mtime
                        file_age = current_time - mtime

                        # Пропускаем файлы, которые были изменены менее чем MIN_AGE_SECONDS назад
                        if file_age < MIN_AGE_SECONDS:
                            continue

                        # Получаем относительный путь
                        rel_path = str(mp4_file.relative_to(recordings_path))

                        # Извлекаем дату и время из имени файла
                        filename = mp4_file.name
                        date_str = 'unknown'
                        time_str = '00-00-00'
                        try:
                            # Ожидаемый формат: YYYY-MM-DD_HH-MM-SS.mp4
                            parts = filename.replace('.mp4', '').split('_')
                            if len(parts) >= 2:
                                date_str = parts[0]
                                time_str = parts[1].replace('-', ':')
                        except:
                            pass

                        # Фильтр по дате (конкретный день)
                        if filter_date and date_str != filter_date:
                            continue

                        # Фильтр по диапазону дат (поддержка YYYY-MM-DD и YYYY-MM-DD_HH-MM)
                        # Формируем строку даты-времени для сравнения: YYYY-MM-DD_HH-MM
                        file_datetime = f"{date_str}_{time_str[:5]}".replace(':', '-')  # 2026-03-26_18-53
                        
                        if filter_date_from:
                            # Если фильтр только дата (без времени), добавляем 00-00
                            from_datetime = filter_date_from if '_' in filter_date_from else f"{filter_date_from}_00-00"
                            if file_datetime < from_datetime:
                                continue
                        
                        if filter_date_to:
                            # Если фильтр только дата (без времени), добавляем 23-59
                            to_datetime = filter_date_to if '_' in filter_date_to else f"{filter_date_to}_23-59"
                            if file_datetime > to_datetime:
                                continue

                        # Фильтр по потоку
                        if filter_stream and not rel_path.startswith(filter_stream + '/'):
                            continue

                        recordings.append({
                            'name': filename,
                            'path': str(mp4_file),
                            'rel_path': rel_path,
                            'size': mp4_file.stat().st_size,
                            'date': date_str,
                            'time': time_str,
                            'mtime': int(mtime),
                            'age': int(file_age)
                        })
                    except (OSError, IOError) as e:
                        print(f"Error processing file {mp4_file}: {e}")

        # Сортировка
        reverse = sort_order.lower() == 'desc'
        if sort_by == 'name':
            recordings.sort(key=lambda x: x['name'], reverse=reverse)
        elif sort_by == 'size':
            recordings.sort(key=lambda x: x['size'], reverse=reverse)
        else:  # date (mtime)
            recordings.sort(key=lambda x: x['mtime'], reverse=reverse)

        # Пагинация
        total_items = len(recordings)
        total_pages = (total_items + per_page - 1) // per_page if total_items > 0 else 1

        # Возвращаем запрошенную страницу
        start_idx = (page - 1) * per_page
        end_idx = start_idx + per_page
        paginated_recordings = recordings[start_idx:end_idx]

        # Формируем ответ с метаданными
        response_data = {
            'data': paginated_recordings,
            'pagination': {
                'page': page,
                'per_page': per_page,
                'total_items': total_items,
                'total_pages': total_pages,
                'has_next': page < total_pages,
                'has_prev': page > 1,
                'next_page': page + 1 if page < total_pages else None,
                'prev_page': page - 1 if page > 1 else None
            },
            'filters': {
                'date': filter_date,
                'date_from': filter_date_from,
                'date_to': filter_date_to,
                'stream': filter_stream
            },
            'sort': {
                'by': sort_by,
                'order': sort_order
            }
        }

        self.send_response(200)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Expose-Headers', 'X-Total-Items, X-Total-Pages, X-Current-Page')
        self.send_header('X-Total-Items', str(total_items))
        self.send_header('X-Total-Pages', str(total_pages))
        self.send_header('X-Current-Page', str(page))
        self.send_header('Content-Length', len(json.dumps(response_data)))
        self.end_headers()
        self.wfile.write(json.dumps(response_data).encode('utf-8'))

    def log_message(self, format, *args):
        """Логирование запросов"""
        print(f"[Recordings API] {args[0]}")


def main():
    server = HTTPServer(('0.0.0.0', PORT), RecordingsHandler)
    print(f"Recordings API server started on port {PORT}")
    print(f"Recordings directory: {RECORDINGS_DIR}")
    print(f"Minimum file age: {MIN_AGE_SECONDS} seconds")
    print(f"Pagination: default page={DEFAULT_PAGE}, per_page={DEFAULT_PER_PAGE}, max={MAX_PER_PAGE}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down server...")
        server.shutdown()


if __name__ == '__main__':
    main()

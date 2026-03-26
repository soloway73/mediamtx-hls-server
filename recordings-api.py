#!/usr/bin/env python3
"""
API сервер для получения списка записей камер.
Фильтрует файлы, которые были изменены менее чем N секунд назад (незавершённая запись).
"""

import os
import json
import time
from http.server import HTTPServer, BaseHTTPRequestHandler
from pathlib import Path

# Путь к хранилищу записей
RECORDINGS_DIR = os.environ.get('RECORDINGS_DIR', '/mnt/video_storage/recordings')

# Минимальный возраст файла в секундах (файлы моложе этого возраста исключаются)
# 120 секунд = 2 минуты — достаточно для завершения записи сегмента
MIN_AGE_SECONDS = int(os.environ.get('MIN_AGE_SECONDS', '120'))

# Порт сервера
PORT = int(os.environ.get('API_PORT', '8082'))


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
        """Возвращает список записей в формате JSON"""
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

        # Сортируем по дате (новые первые)
        recordings.sort(key=lambda x: x['mtime'], reverse=True)

        # Возвращаем JSON
        response_data = {'recordings': recordings}

        self.send_response(200)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Access-Control-Allow-Origin', '*')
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
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down server...")
        server.shutdown()


if __name__ == '__main__':
    main()

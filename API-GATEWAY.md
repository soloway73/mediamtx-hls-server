# API Gateway Documentation
## api.yourdomain.com

Документация по API шлюзу для доступа к MediaMTX серверам.

---

## 📋 Оглавление

- [Общая информация](#общая-информация)
- [Аутентификация](#аутентификация)
- [Основной MediaMTX API](#основной-mediamtx-api)
- [DVOR MediaMTX API](#dvor-mediamtx-api)
- [HLS Потоки](#hls-потоки)
- [Записи](#записи)
- [Примеры использования](#примеры-использования)

---

## Основная информация

**Базовый URL:** `https://api.yourdomain.com`

> ⚠️ **Важно:** Замените `api.yourdomain.com` на ваш реальный домен перед использованием.

Шлюз предоставляет доступ к двум экземплярам MediaMTX:

| Сервер | Описание | Порт API | Порт HLS | Endpoints |
|--------|----------|----------|----------|-----------|
| **Основной** | Главный сервер потоков | 9997 | 8890 | `/api/`, `/v3/` |
| **DVOR** | Сервер для двора | 9998 | 8888 | `/dvor/api/`, `/dvor/v3/` |

**Важно:** Для DVOR сервера доступны два пути:
- `/dvor/api/` - проксируется на `/v3/` (рекомендуется)
- `/dvor/v3/` - прямой доступ к API v3

---

## Аутентификация

Все API endpoints требуют **HTTP Basic Authentication**.

### Учётные данные

| Роль | Пароль | Доступ | Файл паролей |
|------|--------|--------|--------------|
| `admin` | `admin123` | Полный доступ (чтение + запись) | `/etc/nginx/.htpasswd-all` |
| `viewer` | `viewer123` | Только чтение | `/etc/nginx/.htpasswd-all` |

### Пример запроса с авторизацией

```bash
curl -u username:password https://api.yourdomain.com/api/paths/list
```

```javascript
// JavaScript fetch
fetch('https://api.solowaystudio.ru/api/paths/list', {
  headers: {
    'Authorization': 'Basic ' + btoa('username:password')
  }
});
```

---

## Основной MediaMTX API

### Получить список всех путей

```http
GET /api/paths/list
```

**Ответ:**
```json
{
  "items": [
    {
      "name": "mystream",
      "ready": true,
      "readyTime": "2024-01-15T10:30:00Z",
      "tracks": ["video", "audio"],
      "bytesReceived": 1234567,
      "readers": 5
    }
  ]
}
```

### Получить информацию о конкретном пути

```http
GET /api/paths/get/{pathName}
```

**Пример:**
```bash
curl -u admin:password https://api.yourdomain.com/api/paths/get/mystream
```

### Создать путь (publish)

```http
POST /api/paths/publish/{pathName}
Content-Type: application/json
```

### Перезапустить путь

```http
POST /api/paths/record/{pathName}
```

### Остановить путь

```http
POST /api/paths/kick/{pathName}
```

---

## DVOR MediaMTX API

### Получить список всех путей

```http
GET /dvor/api/paths/list
```

**Альтернативный endpoint:**
```http
GET /dvor/v3/paths/list
```

### Получить информацию о конкретном пути

```http
GET /dvor/api/paths/get/{pathName}
```

**Пример:**
```bash
curl -u admin:admin123 https://api.solowaystudio.ru/dvor/api/paths/get/stream
```

**Альтернативный endpoint:**
```bash
curl -u admin:admin123 https://api.solowaystudio.ru/dvor/v3/paths/get/stream
```

### Управление путями DVOR

| Метод | Endpoint | Описание |
|-------|----------|----------|
| `POST` | `/dvor/api/paths/publish/{pathName}` | Создать путь |
| `POST` | `/dvor/api/paths/record/{pathName}` | Начать запись |
| `POST` | `/dvor/api/paths/kick/{pathName}` | Остановить путь |
| `POST` | `/dvor/v3/paths/publish/{pathName}` | Создать путь (альтернатива) |
| `POST` | `/dvor/v3/paths/record/{pathName}` | Начать запись (альтернатива) |
| `POST` | `/dvor/v3/paths/kick/{pathName}` | Остановить путь (альтернатива) |

---

## HLS Потоки

### Основной сервер HLS

```
https://api.solowaystudio.ru/hls/{streamName}/index.m3u8
```

**Примеры:**
- `https://api.solowaystudio.ru/hls/mystream/index.m3u8`
- `https://api.solowaystudio.ru/hls/camera1/index.m3u8`

### DVOR сервер HLS

```
https://api.solowaystudio.ru/dvor/hls/{streamName}/index.m3u8
```

**Примеры:**
- `https://api.solowaystudio.ru/dvor/hls/camera1/index.m3u8`
- `https://api.solowaystudio.ru/dvor/hls/stream/index.m3u8`

### CORS заголовки

HLS endpoints поддерживают CORS для доступа из браузера:

```
Access-Control-Allow-Origin: *
Access-Control-Allow-Methods: GET, OPTIONS
Access-Control-Allow-Headers: Range, Authorization
```

---

## Записи

### Основной сервер записей

#### Список записей (API с пагинацией)

```http
GET /api/recordings
```

**Параметры запроса:**

| Параметр | Тип | По умолчанию | Описание |
|----------|-----|--------------|----------|
| `page` | integer | 1 | Номер страницы |
| `per_page` | integer | 50 | Записей на странице (макс. 100) |
| `sort` | string | "date" | Поле сортировки: `date`, `name`, `size` |
| `order` | string | "desc" | Порядок: `asc`, `desc` |
| `date` | string | null | Фильтр по дате: `YYYY-MM-DD` |
| `date_from` | string | null | Начальная дата диапазона |
| `date_to` | string | null | Конечная дата диапазона |
| `stream` | string | null | Фильтр по потоку |

**Пример запроса:**
```bash
# Записи за 26 марта, страница 1, 20 записей
curl -u admin:password "https://api.yourdomain.com/api/recordings?page=1&per_page=20&date=2026-03-26"

# Записи за период с фильтром по потоку
curl -u admin:password "https://api.yourdomain.com/api/recordings?date_from=2026-03-25&date_to=2026-03-26&stream=mystream"
```

**Ответ:**
```json
{
  "data": [
    {
      "name": "2026-03-26_18-53-35.mp4",
      "rel_path": "mystream/2026-03-26_18-53-35.mp4",
      "size": 22401910,
      "date": "2026-03-26",
      "time": "18:53:35"
    }
  ],
  "pagination": {
    "page": 1,
    "per_page": 20,
    "total_items": 460,
    "total_pages": 23,
    "has_next": true,
    "has_prev": false
  },
  "filters": {
    "date_from": "2026-03-25",
    "date_to": "2026-03-26",
    "stream": "mystream"
  }
}
```

> ⚠️ **Важно:** API автоматически исключает файлы моложе 2 минут (незавершённая запись).

#### Просмотр директории записей

```http
GET /recordings/
```

Возвращает HTML-страницу со списком файлов или JSON при запросе с `Accept: application/json`.

#### Скачивание записи

```http
GET /recordings/{streamName}/{filename}
```

**Пример:**
```bash
curl -u viewer:password -O https://api.yourdomain.com/recordings/mystream/2024-01-15_10-30-00.mp4
```

### DVOR сервер записей

#### Список записей (API)

```http
GET /dvor/api/recordings
```

#### Просмотр директории записей

```http
GET /dvor/recordings/
```

#### Скачивание записи

```http
GET /dvor/recordings/{streamName}/{filename}
```

---

## Примеры использования

### JavaScript (React/Vue)

```javascript
const API_BASE = 'https://api.yourdomain.com';
const AUTH = btoa('username:password');

// Получить список потоков
async function getPaths() {
  const response = await fetch(`${API_BASE}/api/paths/list`, {
    headers: {
      'Authorization': `Basic ${AUTH}`
    }
  });
  return await response.json();
}

// Получить HLS поток
function getHlsUrl(streamName) {
  return `${API_BASE}/hls/${streamName}/index.m3u8`;
}

// Использовать с video.js или hls.js
const player = new Hls();
player.loadSource(getHlsUrl('mystream'));
player.attachMedia(videoElement);
```

### Python

```python
import requests
from requests.auth import HTTPBasicAuth

API_BASE = 'https://api.yourdomain.com'
AUTH = HTTPBasicAuth('username', 'password')

# Получить список потоков
response = requests.get(f'{API_BASE}/api/paths/list', auth=AUTH)
paths = response.json()

# Получить информацию о потоке
stream = requests.get(f'{API_BASE}/api/paths/get/mystream', auth=AUTH)

# Скачать запись
recording = requests.get(f'{API_BASE}/recordings/mystream/2024-01-15.mp4', auth=AUTH)
with open('recording.mp4', 'wb') as f:
    f.write(recording.content)
```

### cURL

```bash
# Список потоков
curl -u admin:password https://api.yourdomain.com/api/paths/list

# Информация о потоке
curl -u admin:password https://api.yourdomain.com/api/paths/get/mystream

# HLS поток (проверка)
curl -I https://api.yourdomain.com/hls/mystream/index.m3u8

# Список записей
curl -u viewer:password https://api.yourdomain.com/api/recordings

# Health check
curl https://api.yourdomain.com/health
```

---

## Health Check

```http
GET /health
```

**Ответ:** `OK` (статус 200)

Не требует авторизации.

---

## Коды ошибок

| Код | Описание |
|-----|----------|
| `200` | Успешный запрос |
| `204` | Успешно, без содержимого (OPTIONS) |
| `401` | Требуется авторизация |
| `403` | Доступ запрещён (неверный домен) |
| `404` | Ресурс не найден |
| `502` | Ошибка шлюза (MediaMTX недоступен) |

---

## Безопасность

1. **Всегда используйте HTTPS** для подключения к API
2. **Храните учётные данные в секрете** (переменные окружения, secrets manager)
3. **Используйте role-based доступ**: `viewer` для чтения, `admin` для записи
4. **Ограничьте доступ по домену** — только `api.yourdomain.com`

---

## Поддержка

Вопросы и предложения направляйте разработчикам.

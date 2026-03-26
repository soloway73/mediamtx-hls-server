# DVOR Stream API - Документация

## Базовый URL

```
http://87.76.15.163:8081
```

## Авторизация

Все запросы к API требуют Basic Authentication:

```
Authorization: Basic YWRtaW46YWRtaW4xMjM=
```

Где `YWRtaW46YWRtaW4xMjM=` = `admin:admin123`

---

## Endpoints

### 1. Получить список всех путей

**Запрос:**
```
GET /api/v3/paths/list
```

**Пример:**
```typescript
const response = await fetch('http://87.76.15.163:8081/api/v3/paths/list', {
  headers: {
    'Authorization': 'Basic ' + btoa('admin:admin123'),
  },
});
const data = await response.json();
```

**Ответ:**
```json
{
  "itemCount": 2,
  "pageCount": 1,
  "items": [
    {
      "name": "stream",
      "confName": "stream",
      "ready": true,
      "online": true,
      "tracks": ["H264"],
      "readers": []
    },
    {
      "name": "react-stream",
      "confName": "react-stream",
      "ready": false,
      "online": false,
      "tracks": [],
      "readers": []
    }
  ]
}
```

---

### 2. Получить статус конкретного пути

**Запрос:**
```
GET /v3/paths/get/{pathName}
```

⚠️ **Важно:** Используйте `{pathName}` в URL, а не `?name={pathName}`

**Пример:**
```typescript
const response = await fetch('http://87.76.15.163:8081/v3/paths/get/stream', {
  headers: {
    'Authorization': 'Basic ' + btoa('admin:admin123'),
  },
});
const data = await response.json();
```

**Ответ:**
```json
{
  "name": "stream",
  "confName": "stream",
  "ready": true,
  "readyTime": "2026-03-15T06:43:00.198Z",
  "available": true,
  "availableTime": "2026-03-15T06:43:00.198Z",
  "online": true,
  "onlineTime": "2026-03-15T06:43:00.198Z",
  "source": {
    "type": "rtspSource",
    "id": ""
  },
  "tracks": ["H264"],
  "bytesReceived": 41998554,
  "bytesSent": 0,
  "readers": []
}
```

---

### 3. Health Check (без авторизации)

**Запрос:**
```
GET /health
```

**Ответ:**
```
healthy
```

---

## Записи (Recordings API)

### Получить список потоков

**Запрос:**
```
GET /api/recordings/streams
```

**Ответ:**
```json
{
  "streams": ["mystream", "mystream2", "test"]
}
```

**Пример:**
```typescript
fetch('https://api.solowaystudio.ru/api/recordings/streams', {
  headers: { 'Authorization': 'Basic ' + btoa('admin:ranetki328') }
})
  .then(res => res.json())
  .then(data => console.log(data.streams)); // ["mystream", "mystream2", "test"]
```

---

### Получить список записей с пагинацией

**Запрос:**
```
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
| `date_from` | string | null | Начальная дата диапазона: `YYYY-MM-DD` или `YYYY-MM-DD_HH-MM` |
| `date_to` | string | null | Конечная дата диапазона: `YYYY-MM-DD` или `YYYY-MM-DD_HH-MM` |
| `stream` | string | null | Фильтр по потоку: `mystream`, `mystream2` |

**Примеры:**
```typescript
// Первая страница, 20 записей
fetch('https://api.solowaystudio.ru/api/recordings?page=1&per_page=20', {
  headers: { 'Authorization': 'Basic ' + btoa('admin:ranetki328') }
});

// Записи за период (25-26 марта)
fetch('https://api.solowaystudio.ru/api/recordings?date_from=2026-03-25&date_to=2026-03-26', {
  headers: { 'Authorization': 'Basic ' + btoa('admin:ranetki328') }
});

// Записи за период с временем (с 18:00 до 18:30)
fetch('https://api.solowaystudio.ru/api/recordings?date_from=2026-03-26_18-00&date_to=2026-03-26_18-30', {
  headers: { 'Authorization': 'Basic ' + btoa('admin:ranetki328') }
});

// Фильтр по потоку + сортировка по размеру
fetch('https://api.solowaystudio.ru/api/recordings?stream=mystream&sort=size&order=asc', {
  headers: { 'Authorization': 'Basic ' + btoa('admin:ranetki328') }
});
```

**Ответ:**
```json
{
  "data": [
    {
      "name": "2026-03-26_18-53-35.mp4",
      "path": "/recordings/mystream/2026-03-26_18-53-35.mp4",
      "rel_path": "mystream/2026-03-26_18-53-35.mp4",
      "size": 22401910,
      "date": "2026-03-26",
      "time": "18:53:35",
      "mtime": 1774551515,
      "age": 376
    }
  ],
  "pagination": {
    "page": 1,
    "per_page": 20,
    "total_items": 460,
    "total_pages": 23,
    "has_next": true,
    "has_prev": false,
    "next_page": 2,
    "prev_page": null
  },
  "filters": {
    "date": null,
    "date_from": "2026-03-25",
    "date_to": "2026-03-26",
    "stream": null
  },
  "sort": {
    "by": "date",
    "order": "desc"
  }
}
```

**Важно:** API автоматически исключает файлы моложе 2 минут (незавершённая запись).

---

### Скачать или воспроизвести запись

**Запрос:**
```
GET /recordings/{rel_path}
```

**Пример:**
```typescript
// URL для воспроизведения в video.js
const videoUrl = `https://api.solowaystudio.ru/recordings/mystream/2026-03-26_18-53-35.mp4`;

// Скачать файл
const downloadUrl = `${videoUrl}?download=1`;
```

**Пример воспроизведения:**
```typescript
// React компонент
const VideoPlayer: React.FC<{ recording: Recording }> = ({ recording }) => {
  const videoUrl = `https://api.solowaystudio.ru/recordings/${recording.rel_path}`;
  
  return (
    <video controls width="100%">
      <source src={videoUrl} type="video/mp4" />
      Ваш браузер не поддерживает видео
    </video>
  );
};
```

---

## React Service Пример

```typescript
// src/services/stream.service.ts

const API_BASE = 'http://87.76.15.163:8081';
const AUTH_TOKEN = btoa('admin:admin123');

export const streamService = {
  /**
   * Получить список всех путей
   */
  async getAllPaths() {
    const response = await fetch(`${API_BASE}/api/v3/paths/list`, {
      headers: {
        'Authorization': `Basic ${AUTH_TOKEN}`,
      },
    });
    
    if (!response.ok) {
      throw new Error(`API error: ${response.status}`);
    }
    
    return response.json();
  },
  
  /**
   * Получить статус конкретного пути
   * @param pathName - имя пути (например, 'stream' или 'react-stream')
   */
  async getPathStatus(pathName: string) {
    const response = await fetch(`${API_BASE}/v3/paths/get/${pathName}`, {
      headers: {
        'Authorization': `Basic ${AUTH_TOKEN}`,
      },
    });
    
    if (!response.ok) {
      throw new Error(`API error: ${response.status}`);
    }
    
    return response.json();
  },
  
  /**
   * Получить HLS URL для воспроизведения
   * @param pathName - имя пути
   */
  getHlsUrl(pathName: string): string {
    // Для HLS используется отдельная авторизация в URL
    return `${API_BASE}/hls/${pathName}.m3u8`;
  },
};
```

---

## Использование в React компоненте

```typescript
// src/components/StreamStatus.tsx
import React, { useEffect, useState } from 'react';
import { streamService } from '../services/stream.service';

interface StreamStatusProps {
  streamName: string;
}

export const StreamStatus: React.FC<StreamStatusProps> = ({ streamName }) => {
  const [status, setStatus] = useState<any>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  
  useEffect(() => {
    const fetchStatus = async () => {
      try {
        const data = await streamService.getPathStatus(streamName);
        setStatus(data);
        setError(null);
      } catch (err) {
        setError(err instanceof Error ? err.message : 'Unknown error');
      } finally {
        setLoading(false);
      }
    };
    
    fetchStatus();
    
    // Обновлять статус каждые 5 секунд
    const interval = setInterval(fetchStatus, 5000);
    return () => clearInterval(interval);
  }, [streamName]);
  
  if (loading) return <div>Загрузка...</div>;
  if (error) return <div>Ошибка: {error}</div>;
  
  return (
    <div className="stream-status">
      <span className={`indicator ${status.online ? 'online' : 'offline'}`}>
        {status.online ? '● В эфире' : '● Оффлайн'}
      </span>
      <span className="ready">
        {status.ready ? 'Готов' : 'Не готов'}
      </span>
      {status.tracks?.length > 0 && (
        <span className="tracks">
          Треки: {status.tracks.join(', ')}
        </span>
      )}
    </div>
  );
};
```

---

## CORS

Сервер поддерживает CORS для запросов из браузера:

**Заголовки в ответе:**
```
Access-Control-Allow-Origin: http://localhost:5173
Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS
Access-Control-Allow-Headers: DNT,User-Agent,X-Requested-With,If-Modified-Since,Cache-Control,Content-Type,Range,Authorization
Access-Control-Max-Age: 1728000
```

**Preflight запрос:**
```typescript
// Браузер автоматически отправляет OPTIONS запрос
fetch('http://87.76.15.163:8081/v3/paths/get/stream', {
  method: 'OPTIONS',
  headers: {
    'Access-Control-Request-Method': 'GET',
    'Origin': 'http://localhost:5173',
  },
});
```

---

## Учётные данные

| Сервис | Логин | Пароль |
|--------|-------|--------|
| API | `admin` | `admin123` |
| HLS Stream | `admin` | `admin123` |
| Recordings | `admin` | `admin123` |
| User (read-only) | `user` | `user123` |

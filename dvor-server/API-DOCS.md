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

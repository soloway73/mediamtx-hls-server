# DVOR Server - HLS Streaming Server

Сервер для приёма RTSP потока с камеры и трансляции через HLS с авторизацией и записью.

## Быстрый старт

```bash
cd dvor-server
docker compose up -d
```

## Доступы

| Пользователь | Пароль   | Назначение          |
|-------------|----------|---------------------|
| admin       | admin123 | Полный доступ       |
| user        | user123  | Только просмотр     |

> ⚠️ **Важно:** Смените пароли по умолчанию перед публикацией в production!

**API доступы (mediamtx внутренний):**
| Пользователь | Пароль |
|-------------|--------|
| admin       | admin  |

## Порты

| Сервис   | Порт  | Описание                    |
|---------|-------|----------------------------|
| nginx   | 8081  | Веб-сервер с авторизацией   |
| mediamtx| 8555  | RTSP вход                   |
| mediamtx| 8888  | HLS выход                   |
| mediamtx| 9998  | API (v3)                    |
| mediamtx| 1936  | RTMP                        |

## URLs

### Основные
- **HLS поток**: `http://localhost:8081/hls/stream.m3u8`
- **Тестовый плеер**: `http://localhost:8081/player.html`
- **Записи**: `http://localhost:8081/recordings/`
- **Просмотр записей**: `http://localhost:8081/recordings.html`
- **API (список путей)**: `http://localhost:8081/api/v3/paths/list`
- **Health check**: `http://localhost:8081/health`

### Прямой доступ к mediamtx
- HLS: `http://localhost:8888/stream/index.m3u8`
- API: `http://localhost:9998/v3/paths/list`

## Запись потоков

Запись включена по умолчанию для всех путей.

### Параметры записи
- **Формат**: MP4 (fmp4)
- **Длительность сегмента**: 1 час
- **Хранение**: 24 часа
- **Путь**: `./recordings/{path}/{дата}_{время}.mp4`

### Просмотр записей

1. **Через веб-интерфейс**: `http://localhost:8081/recordings.html`
2. **Через nginx**: `http://localhost:8081/recordings/`
3. **Прямой доступ к файлам**:
   ```bash
   ls -la ./recordings/stream/
   ```

### API для управления записями

```bash
# Получить список записей (через файловую систему)
curl -u admin:admin123 http://localhost:8081/recordings/stream/

# Принудительная запись через API
curl -X POST -u admin:admin http://localhost:9998/v3/paths/record/start?path=stream

# Остановить запись
curl -X POST -u admin:admin http://localhost:9998/v3/paths/record/stop?path=stream
```

## Подключение в React приложении

### Воспроизведение HLS потока

```jsx
import { useEffect, useRef } from 'react';
import Hls from 'hls.js';

function VideoPlayer() {
  const videoRef = useRef(null);

  useEffect(() => {
    const video = videoRef.current;
    if (Hls.isSupported()) {
      const hls = new Hls({
        xhrSetup: (xhr) => {
          xhr.setRequestHeader('Authorization', 
            'Basic ' + btoa('admin:admin123'));
        }
      });
      hls.loadSource('http://localhost:8081/hls/stream.m3u8');
      hls.attachMedia(video);
    } else if (video.canPlayType('application/vnd.apple.mpegurl')) {
      video.src = 'http://admin:admin123@localhost:8081/hls/stream.m3u8';
    }
  }, []);

  return <video ref={videoRef} controls />;
}
```

### Публикация потока из браузера (WebRTC)

```javascript
const pc = new RTCPeerConnection({
  iceServers: [{ urls: 'stun:stun.l.google.com:19302' }]
});

const stream = await navigator.mediaDevices.getUserMedia({ video: true, audio: true });
stream.getTracks().forEach(track => pc.addTrack(track, stream));

const offer = await pc.createOffer();
await pc.setLocalDescription(offer);

const response = await fetch('http://localhost:8889/v3/whep?path=react-stream', {
  method: 'POST',
  headers: { 
    'Content-Type': 'application/sdp',
    'Authorization': 'Basic ' + btoa('admin:admin')
  },
  body: pc.localDescription.sdp
});

const answer = await response.text();
await pc.setRemoteDescription({ type: 'answer', sdp: answer });
```

## Управление через API

### Получить список путей
```bash
curl -u admin:admin123 http://localhost:8081/api/v3/paths/list
```

### Получить статус пути
```bash
curl -u admin:admin123 "http://localhost:8081/api/v3/paths/get?name=stream"
```

### Перезапустить путь
```bash
curl -X POST -u admin:admin123 "http://localhost:8081/api/v3/paths/restart?name=stream"
```

## Остановка

```bash
docker compose down
```

## Просмотр логов

```bash
# Все логи
docker compose logs -f

# Только mediamtx
docker compose logs -f mediamtx

# Только nginx
docker compose logs -f nginx
```

## Структура файлов

```
dvor-server/
├── docker-compose.yml          # Конфигурация Docker
├── mediamtx.yml                # Конфигурация MediaMTX
├── recordings/                 # Записи потоков
│   └── stream/
│       └── 2026-03-14_22-43-37.mp4.mp4
├── nginx/
│   ├── nginx.conf              # Конфигурация nginx
│   ├── .htpasswd               # Пользователи
│   └── static/
│       ├── player.html         # Тестовый плеер
│       └── recordings.html     # Интерфейс записей
└── README.md
```

## Настройка записи

Для изменения параметров записи отредактируйте `mediamtx.yml`:

```yaml
# Включить запись
record: yes

# Путь к записям
recordPath: /recordings/%path/%Y-%m-%d_%H-%M-%S.mp4

# Формат: fmp4, mpegts, mp4, mkv
recordFormat: fmp4

# Длительность одного файла записи
recordSegmentDuration: 1h

# Удалять записи старше
recordDeleteAfter: 24h

# Для конкретного пути
paths:
  stream:
    source: rtsp://192.168.3.218:8554/stream
    record: yes  # Включить запись для этого пути
```

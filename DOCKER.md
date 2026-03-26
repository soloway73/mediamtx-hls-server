# Быстрый старт с Docker

## 📋 Требования

- Docker и Docker Compose на сервере
- Белый IP: **87.76.15.163**
- Доступ к камере: `rtsp://192.168.3.229:8554/stream`

---

## 🚀 Установка

### Шаг 1: Запуск MediaMTX

```bash
cd /path/to/server
docker compose up -d
```

### Шаг 2: Проверка

```bash
docker compose ps
docker compose logs -f mediamtx
```

---

## 📦 Деплой фронтенда

### На локальной машине (Windows)

```bash
cd camera-viewer
npm run build
```

### Копирование на сервер

```bash
scp -r dist/* user@87.76.15.163:/var/www/camera-viewer/
```

---

## 🔧 Настройка Nginx

Создайте файл `/etc/nginx/conf.d/camera-viewer.conf`:

```nginx
server {
    listen 80;
    server_name 87.76.15.163;

    root /var/www/camera-viewer;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /hls/ {
        proxy_pass http://127.0.0.1:8889/;
        proxy_http_version 1.1;
        proxy_set_header Connection '';
        proxy_buffering off;
        proxy_cache off;
        proxy_chunked_transfer_encoding off;
        add_header Access-Control-Allow-Origin *;
    }

    location /api/ {
        proxy_pass http://127.0.0.1:9997/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

Примените конфигурацию:

```bash
sudo nginx -t
sudo systemctl reload nginx
```

---

## ✅ Проверка

1. Откройте: **http://87.76.15.163**
2. HLS поток: `http://87.76.15.163:8889/mystream.m3u8`

---

## 🛠️ Управление

```bash
# Статус
docker compose ps

# Логи
docker compose logs -f

# Перезапуск
docker compose restart

# Остановить
docker compose down

# Обновить образ
docker compose pull
docker compose up -d
```

---

## 📁 Файлы

- `docker-compose.yml` — конфигурация контейнера
- `mediamtx.yml` — резервный конфиг (не используется при Docker)
- `nginx.conf` — конфиг для Nginx

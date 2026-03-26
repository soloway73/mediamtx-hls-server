# MediaMTX + Nginx — HLS Streaming Server

[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![MediaMTX](https://img.shields.io/badge/MediaMTX-latest-green.svg)](https://github.com/bluenviron/mediamtx)

Система для трансляции RTSP-потоков IP-камер через HLS с низкой задержкой.

> ⚠️ **Важно:** Перед развёртыванием в production обязательно ознакомьтесь с [SECURITY.md](SECURITY.md) и выполните все рекомендации по безопасности!

## 📋 Архитектура

```
┌─────────────┐     ┌──────────────┐     ┌─────────────┐     ┌──────────┐
│ IP-камера   │────▶│ MediaMTX     │────▶│ Nginx       │────▶│ Браузер  │
│ RTSP:554    │     │ (Docker)     │     │ (System)    │     │ (HLS)    │
└─────────────┘     └──────────────┘     └─────────────┘     └──────────┘
                      Порты: 8554, 8889    Порт: 8080
                      API: 9997
```

## 🚀 Быстрый старт

### Вариант 1: С тестовым потоком (ffmpeg)

```bash
cd /path/to/your/nginx-proxy-manager/server
docker-compose -f docker-compose-ffmpeg.yml up -d
```

Проверка:
- HLS поток: `http://YOUR_SERVER_IP:8889/test/index.m3u8`
- Тестовая страница: `http://YOUR_SERVER_IP:8889/test/`

### Вариант 2: С вашей камерой

1. Отредактируйте `mediamtx.yml`:
```yaml
paths:
  mystream:
    source: rtsp://username:password@YOUR_CAMERA_IP:554/stream
```

2. Запустите:
```bash
docker-compose up -d
```

> 📖 Полную документацию см. в [API-GATEWAY.md](API-GATEWAY.md) и [SECURITY.md](SECURITY.md)

---

## 🔧 Сетевые настройки (ВАЖНО!)

### Проблема: Камера в локальной сети, Docker на сервере

Если камера находится в другой сети (например, `192.168.x.x`), а Docker-контейнер на публичном сервере:

#### Вариант 1: VPN (рекомендуется)
Настройте VPN (WireGuard/OpenVPN) между сетью с камерой и сервером.

#### Вариант 2: SSH туннель
```bash
# На сервере создайте SSH туннель к сети с камерой
ssh -N -R 192.168.3.229:554:localhost:554 user@gateway-to-camera-network
```

#### Вариант 3: Проброс портов на роутере камеры
Настройте на роутере камеры проброс порта 554 на публичный IP.

#### Вариант 4: Использовать host.docker.internal
В `mediamtx.yml`:
```yaml
source: rtsp://host.docker.internal:554/stream
```
И запустите камеру на хост-машине или настройте доступ через сеть хоста.

---

## 📁 Структура файлов

| Файл | Описание |
|------|----------|
| `docker-compose.yml` | Конфигурация Docker-контейнера MediaMTX |
| `mediamtx.yml` | Конфигурация MediaMTX (пути, кодеки, запись) |
| `nginx.conf` | Конфигурация Nginx (reverse proxy, HLS, API) |
| `nginx-api.conf` | Конфигурация Nginx API Gateway |
| `API-GATEWAY.md` | Документация по API |
| `SECURITY.md` | Руководство по безопасности |
| `.env.example` | Шаблон переменных окружения |
| `DEPRECATED_*.sh` | Устаревшие скрипты для systemd (не использовать) |

---

## 📁 Структура проекта

```
server/
├── docker-compose*.yml       # Docker Compose конфигурации
├── mediamtx.yml              # Конфигурация MediaMTX
├── nginx.conf                # Конфигурация Nginx (основной)
├── nginx-api.conf            # Конфигурация Nginx (API Gateway)
├── dvor-server/              # DVOR сервер (отдельный экземпляр)
│   ├── docker-compose.yml
│   ├── mediamtx.yml
│   ├── nginx/
│   └── README.md
├── README.md                 # Эта документация
├── SECURITY.md               # Руководство по безопасности
├── API-GATEWAY.md            # API документация
├── .env.example              # Шаблон переменных окружения
└── .gitignore                # Git ignore файл
```

---

## 🔐 Безопасность

### 1. Базовая авторизация для API

API endpoints защищены базовой авторизацией. Есть два уровня доступа:

| Пользователь | Пароль | Права доступа |
|--------------|--------|---------------|
| `admin` | `admin123` | Полный доступ к API (чтение, запись, настройки) |
| `viewer` | `viewer123` | Только просмотр записей (`/api/recordings`, `/recordings/`) |

> ⚠️ **Важно:** Перед публикацией в production смените пароли по умолчанию!

**Примеры использования:**

```bash
# Admin - доступ ко всем API
curl -u admin:admin123 http://YOUR_SERVER_IP:8080/api/paths/list
curl -u admin:admin123 http://YOUR_SERVER_IP:8080/api/config/global/get

# Viewer - только просмотр записей (доступ к API настроек заблокирован)
curl -u viewer:viewer123 http://YOUR_SERVER_IP:8080/api/recordings
curl -u viewer:viewer123 http://YOUR_SERVER_IP:8080/recordings/

# Без авторизации (вернёт 401)
curl http://YOUR_SERVER_IP:8080/api/paths/list
```

**Файлы конфигурации:**
- `/etc/nginx/.htpasswd` — файл с паролями для admin (доступ ко всем API)
- `/etc/nginx/.htpasswd-all` — файл с паролями для admin и viewer (доступ к записям)
- `mediamtx.yml` — настройки авторизации MediaMTX (`authInternalUsers`)

**Смена пароля:**
```bash
# Сгенерировать новый хеш
openssl passwd -apr1 'новый_пароль'

# Записать в файл (для admin)
echo 'admin:$apr1$...' | sudo tee /etc/nginx/.htpasswd

# Записать в файл (для admin + viewer)
printf 'admin:$apr1$...\nviewer:$apr1$...\n' | sudo tee /etc/nginx/.htpasswd-all
```

### 2. HTTPS (рекомендуется)
Используйте Let's Encrypt:
```bash
sudo apt install certbot python3-certbot-nginx
sudo certbot --nginx -d your-domain.com
```

### 3. Ограничение доступа к API
Добавьте в `nginx.conf`:
```nginx
location /api/ {
    allow 192.168.1.0/24;  # Разрешить только локальной сети
    deny all;
    ...
}
```

---

## 🛠 Управление

### Docker Compose
```bash
# Запуск
docker-compose up -d

# Остановка
docker-compose down

# Логи
docker-compose logs -f mediamtx

# Перезапуск
docker-compose restart mediamtx
```

### Nginx
```bash
# Статус
sudo systemctl status nginx

# Перезапуск
sudo systemctl reload nginx

# Логи
sudo tail -f /var/log/nginx/camera-viewer.error.log
```

---

## 📊 Мониторинг

### API запросы (с авторизацией)
```bash
# Список потоков
curl -u admin:admin123 http://localhost:8080/api/paths/list

# Статистика по потоку
curl -u admin:admin123 http://localhost:8080/api/paths/get?name=mystream

# Конфигурация
curl -u admin:admin123 http://localhost:8080/api/config/global/get

# Список записей
curl -u admin:admin123 http://localhost:8080/api/recordings
```

### Проверка HLS
```bash
# Проверка доступности плейлиста
curl -I http://localhost:8889/mystream/index.m3u8

# Просмотр сегментов (если установлен ffplay)
ffplay http://localhost:8889/mystream/index.m3u8
```

---

## ❓ Troubleshooting

### MediaMTX не видит камеру
```bash
# Проверка доступности камеры из контейнера
docker exec mediamtx ping YOUR_CAMERA_IP

# Проверка RTSP потока
docker exec mediamtx ffmpeg -i rtsp://YOUR_CAMERA_IP:554/stream -t 5 -c copy /tmp/test.ts
```

### HLS не работает в браузере
- Проверьте CORS в `nginx.conf`
- Убедитесь, что фронтенд использует правильный URL: `/hls/mystream.m3u8`
- Проверьте консоль браузера на ошибки CORS

### Задержка потока > 5 секунд
В `mediamtx.yml` уменьшите латентность:
```yaml
hlsSegmentCount: 2
hlsSegmentDuration: 0.5s
hlsPartDuration: 0.2s
hlsTargetLatency: 1s
```

---

## 📝 Примечания

- Файлы `DEPRECATED_mediamtx.service` и `DEPRECATED_install-mediamtx.sh` **не используются** при развёртывании через Docker
- Для production рекомендуется настроить HTTPS и авторизацию API
- Запись потоков отключена по умолчанию (включите в `mediamtx.yml` при необходимости)

---

## 📄 Лицензия

Этот проект распространяется под лицензией MIT. См. файл [LICENSE](LICENSE) для подробностей.

---

## 🤝 Вклад в проект

1. Fork репозиторий
2. Создайте feature branch (`git checkout -b feature/amazing-feature`)
3. Commit изменения (`git commit -m 'Add amazing feature'`)
4. Push в branch (`git push origin feature/amazing-feature`)
5. Откройте Pull Request

---

## 📞 Поддержка

- Документация: [API-GATEWAY.md](API-GATEWAY.md)
- Безопасность: [SECURITY.md](SECURITY.md)
- Issues: [GitHub Issues](https://github.com/yourusername/nginx-proxy-manager/issues)

# Чек-лист для публикации на GitHub

## ✅ Выполнено

### Безопасность
- [x] Создан `.gitignore` для исключения чувствительных файлов
- [x] Создан `.env.example` шаблон переменных окружения
- [x] Пароли заменены на плейсхолдеры в конфигурационных файлах
- [x] IP-адреса заменены на плейсхолдеры
- [x] Домены заменены на плейсхолдеры (`yourdomain.com`)
- [x] Пути к файлам заменены на общие (`/path/to/...`)
- [x] Создан `SECURITY.md` с инструкциями по безопасности
- [x] Файлы `.htpasswd` добавлены в `.gitignore`

### Документация
- [x] Обновлён `README.md` для публичного репозитория
- [x] Создан `LICENSE` (MIT)
- [x] Создан `CONTRIBUTING.md` для контрибьюторов
- [x] Обновлён `API-GATEWAY.md` с плейсхолдерами
- [x] Обновлены конфиги `dvor-server` с плейсхолдерами

### GitHub инфраструктура
- [x] Созданы Issue Templates (bug report, feature request)
- [x] Создан Pull Request Template
- [x] Создан GitHub Actions workflow для валидации

---

## 📋 Следующие шаги

### 1. Инициализация Git репозитория

```bash
cd /path/to/your/nginx-proxy-manager/server

# Инициализация Git
git init

# Проверка статуса (убедитесь, что нет чувствительных файлов)
git status

# Добавление всех файлов
git add .

# Первый коммит
git commit -m "Initial commit: MediaMTX + Nginx HLS Streaming Server"
```

### 2. Создание репозитория на GitHub

1. Перейдите на https://github.com/new
2. Создайте новый репозиторий (например, `nginx-proxy-manager`)
3. **Не инициализируйте** репозиторий с README (уже есть)

### 3. Публикация на GitHub

```bash
# Добавьте удалённый репозиторий
git remote add origin https://github.com/yourusername/nginx-proxy-manager.git

# Переименуйте ветку в main
git branch -M main

# Отправьте код
git push -u origin main
```

### 4. После публикации

- [ ] Настройте GitHub Pages для документации (опционально)
- [ ] Добавьте описание репозитория на GitHub
- [ ] Добавьте темы (topics): `mediamtx`, `nginx`, `hls`, `streaming`, `rtsp`
- [ ] Настройте GitHub Actions в настройках репозитория

---

## ⚠️ Важно проверить перед публикацией

### Файлы, которые НЕ должны попасть в репозиторий:

```bash
# Проверьте, что эти файлы отсутствуют:
.env
.htpasswd
.htpasswd-all
*.pem
*.key
recordings/
*.log
```

### Конфигурационные файлы должны содержать плейсхолдеры:

- [ ] `mediamtx.yml` — нет реальных RTSP паролей
- [ ] `dvor-server/mediamtx.yml` — нет реальных RTSP паролей
- [ ] `nginx.conf` — нет реальных доменов
- [ ] `nginx-api.conf` — нет реальных доменов
- [ ] `docker-compose.yml` — нет реальных путей
- [ ] `dvor-server/docker-compose.yml` — нет реальных путей

---

## 🔒 Рекомендации по безопасности

1. **Двухфакторная аутентификация** на GitHub
2. **Protected Branches** для `main`
3. **Require Pull Request** для всех изменений
4. **Secret Scanning** включён в настройках репозитория

---

**Дата подготовки:** 26 марта 2026

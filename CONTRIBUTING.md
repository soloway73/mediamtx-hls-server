# Contributing Guidelines

Спасибо за интерес к проекту! Вот как вы можете помочь:

## Как внести вклад

### 1. Найдите задачу

- Проверьте открытые [Issues](https://github.com/yourusername/nginx-proxy-manager/issues)
- Создайте новый Issue для обсуждения новой функции

### 2. Fork и Branch

```bash
# Fork репозиторий на GitHub
# Клонируйте ваш fork
git clone https://github.com/yourusername/nginx-proxy-manager.git

# Создайте feature branch
git checkout -b feature/amazing-feature
```

### 3. Внесите изменения

- Следуйте стилю кода проекта
- Добавляйте комментарии только там, где это необходимо
- Обновляйте документацию при изменении функционала

### 4. Тестирование

Проверьте изменения:

```bash
# Проверка Docker конфигураций
docker-compose config

# Запуск тестового окружения
docker-compose -f docker-compose-ffmpeg.yml up -d
```

### 5. Commit

```bash
git commit -m "Add amazing feature"
```

### 6. Pull Request

- Push в branch: `git push origin feature/amazing-feature`
- Откройте Pull Request на GitHub
- Заполните описание PR

## Стандарты кода

### Конфигурационные файлы

- Используйте YAML для Docker и MediaMTX конфигов
- Используйте плейсхолдеры для чувствительных данных (`YOUR_CAMERA_IP`, `YOUR_PASSWORD`)
- Добавляйте комментарии для сложных настроек

### Документация

- Пишите на русском языке
- Используйте Markdown форматирование
- Добавляйте примеры кода

## Безопасность

- **Никогда не коммитьте пароли, ключи или токены**
- Используйте `.env.example` для шаблонов
- Следуйте рекомендациям из [SECURITY.md](SECURITY.md)

## Вопросы?

Создайте [Issue](https://github.com/yourusername/nginx-proxy-manager/issues) для обсуждения.

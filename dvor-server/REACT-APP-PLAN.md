# План разработки React приложения для DVOR Stream Server

## 📋 Обзор проекта

Приложение для авторизации, просмотра прямой трансляции и управления записями с камеры видеонаблюдения.

**Сервер:** `http://87.76.15.163:8081`

---

## 🏗️ Архитектура системы

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         Клиент (React App)                              │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐   │
│  │   Авторизация│  │  Live Stream│  │   Записи    │  │    API      │   │
│  └─────────────┘  └─────────────┘  └─────────────┘  └─────────────┘   │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                                    │ HTTPS/HTTP
                                    ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                    DVOR Stream Server (87.76.15.163:8081)               │
│  ┌─────────────────────────────────────────────────────────────────┐   │
│  │                        Nginx (reverse proxy)                     │   │
│  │  • Авторизация (Basic Auth)                                     │   │
│  │  • CORS заголовки                                               │   │
│  │  • Маршрутизация запросов                                       │   │
│  └─────────────────────────────────────────────────────────────────┘   │
│                                    │                                    │
│           ┌────────────────────────┼────────────────────────┐          │
│           ▼                        ▼                        ▼          │
│  ┌─────────────────┐   ┌─────────────────┐   ┌─────────────────┐      │
│  │   MediaMTX      │   │   MediaMTX      │   │   Файловая      │      │
│  │   (HLS Stream)  │   │   (API v3)      │   │   система       │      │
│  │   :8888         │   │   :9997         │   │   (Записи)      │      │
│  └─────────────────┘   └─────────────────┘   └─────────────────┘      │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                                    │ RTSP
                                    ▼
                          ┌─────────────────┐
                          │   IP Камера     │
                          │ 192.168.3.218   │
                          └─────────────────┘
```

---

## 📁 Структура проекта

```
dvor-react-app/
├── public/
│   ├── index.html
│   └── favicon.ico
├── src/
│   ├── components/
│   │   ├── Auth/
│   │   │   ├── LoginForm.tsx
│   │   │   ├── AuthProvider.tsx
│   │   │   └── ProtectedRoute.tsx
│   │   ├── LiveStream/
│   │   │   ├── StreamPlayer.tsx
│   │   │   ├── StreamControls.tsx
│   │   │   └── StreamStatus.tsx
│   │   ├── Recordings/
│   │   │   ├── RecordingsList.tsx
│   │   │   ├── RecordingItem.tsx
│   │   │   ├── RecordingPlayer.tsx
│   │   │   └── RecordingsFilters.tsx
│   │   ├── Layout/
│   │   │   ├── Header.tsx
│   │   │   ├── Sidebar.tsx
│   │   │   └── Footer.tsx
│   │   └── UI/
│   │       ├── Button.tsx
│   │       ├── Input.tsx
│   │       ├── Modal.tsx
│   │       └── Loader.tsx
│   ├── hooks/
│   │   ├── useAuth.ts
│   │   ├── useStream.ts
│   │   └── useRecordings.ts
│   ├── services/
│   │   ├── api.ts
│   │   ├── auth.service.ts
│   │   ├── stream.service.ts
│   │   └── recordings.service.ts
│   ├── store/
│   │   ├── auth.store.ts
│   │   ├── stream.store.ts
│   │   └── recordings.store.ts
│   ├── types/
│   │   ├── auth.types.ts
│   │   ├── stream.types.ts
│   │   └── recordings.types.ts
│   ├── utils/
│   │   ├── axios.ts
│   │   ├── helpers.ts
│   │   └── constants.ts
│   ├── pages/
│   │   ├── LoginPage.tsx
│   │   ├── DashboardPage.tsx
│   │   ├── LivePage.tsx
│   │   ├── RecordingsPage.tsx
│   │   └── SettingsPage.tsx
│   ├── App.tsx
│   ├── App.routes.tsx
│   └── index.tsx
├── .env
├── .env.example
├── package.json
├── tsconfig.json
├── vite.config.ts
└── README.md
```

---

## 🚀 Этапы разработки

### Этап 1: Настройка проекта (День 1-2)

#### 1.1 Инициализация проекта
```bash
# Создание проекта на Vite + React + TypeScript
npm create vite@latest dvor-react-app -- --template react-ts
cd dvor-react-app
npm install

# Установка основных зависимостей
npm install react-router-dom axios zustand
npm install -D @types/node
```

#### 1.2 Настройка окружения
```bash
# .env файл
VITE_API_BASE_URL=http://87.76.15.163:8081
VITE_HLS_STREAM_URL=http://87.76.15.163:8081/hls/stream.m3u8
VITE_RECORDINGS_URL=http://87.76.15.163:8081/recordings/
VITE_API_VERSION=v3
```

#### 1.3 Настройка ESLint и Prettier
```json
// .prettierrc
{
  "semi": true,
  "trailingComma": "es5",
  "singleQuote": true,
  "printWidth": 100,
  "tabWidth": 2
}
```

---

### Этап 2: Базовая инфраструктура (День 3-4)

#### 2.1 Настройка Axios с интерцепторами
```typescript
// src/utils/axios.ts
import axios from 'axios';

const apiClient = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL,
  timeout: 30000,
  headers: {
    'Content-Type': 'application/json',
  },
});

// Интерцептор для добавления авторизации
apiClient.interceptors.request.use((config) => {
  const token = localStorage.getItem('auth_token');
  if (token) {
    config.headers.Authorization = `Basic ${token}`;
  }
  return config;
});

// Интерцептор для обработки ошибок
apiClient.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response?.status === 401) {
      localStorage.removeItem('auth_token');
      window.location.href = '/login';
    }
    return Promise.reject(error);
  }
);

export default apiClient;
```

#### 2.2 Типы и интерфейсы
```typescript
// src/types/auth.types.ts
export interface User {
  username: string;
  role: 'admin' | 'user';
}

export interface AuthCredentials {
  username: string;
  password: string;
}

export interface AuthResponse {
  user: User;
  token: string;
}

// src/types/stream.types.ts
export interface StreamStatus {
  name: string;
  ready: boolean;
  online: boolean;
  tracks: Track[];
  readers: Reader[];
}

export interface Track {
  codec: string;
  type: string;
}

// src/types/recordings.types.ts
export interface Recording {
  id: string;
  path: string;
  filename: string;
  size: number;
  createdAt: string;
  duration?: number;
  streamName: string;
}

export interface RecordingsListResponse {
  items: Recording[];
  totalCount: number;
}
```

#### 2.3 Store (Zustand)
```typescript
// src/store/auth.store.ts
import { create } from 'zustand';
import { persist } from 'zustand/middleware';

interface AuthState {
  user: User | null;
  isAuthenticated: boolean;
  login: (credentials: AuthCredentials) => Promise<void>;
  logout: () => void;
  checkAuth: () => boolean;
}

export const useAuthStore = create<AuthState>()(
  persist(
    (set, get) => ({
      user: null,
      isAuthenticated: false,
      
      login: async (credentials) => {
        // Проверка credentials через API
        const token = btoa(`${credentials.username}:${credentials.password}`);
        localStorage.setItem('auth_token', token);
        set({ 
          user: { username: credentials.username, role: 'user' },
          isAuthenticated: true 
        });
      },
      
      logout: () => {
        localStorage.removeItem('auth_token');
        set({ user: null, isAuthenticated: false });
      },
      
      checkAuth: () => {
        const token = localStorage.getItem('auth_token');
        return !!token;
      },
    }),
    { name: 'auth-storage' }
  )
);
```

---

### Этап 3: Авторизация (День 5-6)

#### 3.1 Сервис авторизации
```typescript
// src/services/auth.service.ts
import apiClient from '../utils/axios';

export const authService = {
  async validateCredentials(username: string, password: string): Promise<boolean> {
    try {
      const response = await apiClient.get('/api/v3/paths/list', {
        headers: {
          Authorization: `Basic ${btoa(`${username}:${password}`)}`,
        },
      });
      return response.status === 200;
    } catch {
      return false;
    }
  },
  
  async getCurrentUser(token: string): Promise<User> {
    // Декодирование токена для получения username
    const decoded = atob(token);
    const [username] = decoded.split(':');
    return { username, role: username === 'admin' ? 'admin' : 'user' };
  },
};
```

#### 3.2 Компонент формы входа
```typescript
// src/components/Auth/LoginForm.tsx
import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuthStore } from '../../store/auth.store';

export const LoginForm: React.FC = () => {
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  
  const login = useAuthStore((state) => state.login);
  const navigate = useNavigate();
  
  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setLoading(true);
    
    try {
      await login({ username, password });
      navigate('/dashboard');
    } catch {
      setError('Неверный логин или пароль');
    } finally {
      setLoading(false);
    }
  };
  
  return (
    <form onSubmit={handleSubmit}>
      <input
        type="text"
        value={username}
        onChange={(e) => setUsername(e.target.value)}
        placeholder="Логин"
        required
      />
      <input
        type="password"
        value={password}
        onChange={(e) => setPassword(e.target.value)}
        placeholder="Пароль"
        required
      />
      {error && <div className="error">{error}</div>}
      <button type="submit" disabled={loading}>
        {loading ? 'Вход...' : 'Войти'}
      </button>
    </form>
  );
};
```

#### 3.3 Protected Route
```typescript
// src/components/Auth/ProtectedRoute.tsx
import React from 'react';
import { Navigate, useLocation } from 'react-router-dom';
import { useAuthStore } from '../../store/auth.store';

interface ProtectedRouteProps {
  children: React.ReactNode;
  requireAdmin?: boolean;
}

export const ProtectedRoute: React.FC<ProtectedRouteProps> = ({ 
  children, 
  requireAdmin = false 
}) => {
  const { isAuthenticated, user } = useAuthStore();
  const location = useLocation();
  
  if (!isAuthenticated) {
    return <Navigate to="/login" state={{ from: location }} replace />;
  }
  
  if (requireAdmin && user?.role !== 'admin') {
    return <Navigate to="/dashboard" replace />;
  }
  
  return <>{children}</>;
};
```

---

### Этап 4: Live Stream (День 7-10)

#### 4.1 HLS Player компонент
```typescript
// src/components/LiveStream/StreamPlayer.tsx
import React, { useEffect, useRef } from 'react';
import Hls from 'hls.js';
import { useAuthStore } from '../../store/auth.store';

interface StreamPlayerProps {
  streamUrl: string;
  autoPlay?: boolean;
}

export const StreamPlayer: React.FC<StreamPlayerProps> = ({ 
  streamUrl, 
  autoPlay = true 
}) => {
  const videoRef = useRef<HTMLVideoElement>(null);
  const hlsRef = useRef<Hls | null>(null);
  const token = useAuthStore((state) => localStorage.getItem('auth_token'));
  
  useEffect(() => {
    const video = videoRef.current;
    if (!video) return;
    
    const authHeader = token ? `Basic ${token}` : '';
    
    if (Hls.isSupported()) {
      hlsRef.current = new Hls({
        debug: false,
        enableWorker: true,
        lowLatencyMode: true,
        backBufferLength: 90,
        xhrSetup: (xhr) => {
          if (authHeader) {
            xhr.setRequestHeader('Authorization', authHeader);
          }
        },
      });
      
      hlsRef.current.loadSource(streamUrl);
      hlsRef.current.attachMedia(video);
      
      hlsRef.current.on(Hls.Events.MANIFEST_PARSED, () => {
        if (autoPlay) {
          video.play().catch(console.error);
        }
      });
      
      hlsRef.current.on(Hls.Events.ERROR, (_, data) => {
        if (data.fatal) {
          console.error('HLS fatal error:', data);
        }
      });
    } else if (video.canPlayType('application/vnd.apple.mpegurl')) {
      video.src = streamUrl;
      if (autoPlay) {
        video.play().catch(console.error);
      }
    }
    
    return () => {
      if (hlsRef.current) {
        hlsRef.current.destroy();
      }
    };
  }, [streamUrl, autoPlay, token]);
  
  return (
    <div className="stream-player">
      <video 
        ref={videoRef} 
        controls 
        autoPlay={autoPlay}
        muted
        playsInline
        className="video-element"
      />
    </div>
  );
};
```

#### 4.2 Статус потока
```typescript
// src/components/LiveStream/StreamStatus.tsx
import React, { useEffect, useState } from 'react';
import apiClient from '../../utils/axios';

interface StreamStatusData {
  ready: boolean;
  online: boolean;
  viewers: number;
}

export const StreamStatus: React.FC = () => {
  const [status, setStatus] = useState<StreamStatusData | null>(null);
  const [loading, setLoading] = useState(true);
  
  useEffect(() => {
    const fetchStatus = async () => {
      try {
        const response = await apiClient.get('/api/v3/paths/get', {
          params: { name: 'stream' },
        });
        setStatus({
          ready: response.data.ready,
          online: response.data.online,
          viewers: response.data.readers?.length || 0,
        });
      } catch (error) {
        console.error('Failed to fetch stream status:', error);
      } finally {
        setLoading(false);
      }
    };
    
    fetchStatus();
    const interval = setInterval(fetchStatus, 5000);
    return () => clearInterval(interval);
  }, []);
  
  if (loading) return <div>Загрузка статуса...</div>;
  
  return (
    <div className="stream-status">
      <span className={`status-indicator ${status?.online ? 'online' : 'offline'}`}>
        {status?.online ? '● В эфире' : '● Оффлайн'}
      </span>
      {status?.viewers !== undefined && (
        <span className="viewers">👁️ {status.viewers} зрителей</span>
      )}
    </div>
  );
};
```

#### 4.3 Хук для управления потоком
```typescript
// src/hooks/useStream.ts
import { useState, useEffect, useCallback } from 'react';
import apiClient from '../utils/axios';

export const useStream = (streamName: string) => {
  const [isOnline, setIsOnline] = useState(false);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  
  const fetchStatus = useCallback(async () => {
    try {
      const response = await apiClient.get('/api/v3/paths/get', {
        params: { name: streamName },
      });
      setIsOnline(response.data.online || response.data.ready);
      setError(null);
    } catch {
      setError('Не удалось получить статус потока');
      setIsOnline(false);
    } finally {
      setIsLoading(false);
    }
  }, [streamName]);
  
  useEffect(() => {
    fetchStatus();
    const interval = setInterval(fetchStatus, 5000);
    return () => clearInterval(interval);
  }, [fetchStatus]);
  
  const restartStream = async () => {
    try {
      await apiClient.post('/api/v3/paths/restart', null, {
        params: { name: streamName },
      });
      await fetchStatus();
    } catch {
      throw new Error('Не удалось перезапустить поток');
    }
  };
  
  return { isOnline, isLoading, error, restartStream, refetch: fetchStatus };
};
```

---

### Этап 5: Записи (День 11-14)

#### 5.1 Сервис записей
```typescript
// src/services/recordings.service.ts
import apiClient from '../utils/axios';
import { Recording, RecordingsListResponse } from '../types/recordings.types';

export const recordingsService = {
  async getRecordings(streamName?: string, date?: string): Promise<Recording[]> {
    let url = '/recordings/';
    if (streamName) {
      url += `${streamName}/`;
    }
    
    const response = await apiClient.get(url, {
      params: date ? { date } : {},
      responseType: 'text',
    });
    
    // Парсинг HTML индекса nginx
    return this.parseNginxIndex(response.data, streamName || '');
  },
  
  parseNginxIndex(html: string, basePath: string): Recording[] {
    const recordings: Recording[] = [];
    const regex = /<a href="([^"]+\.mp4[^"]*)">([^<]+\.mp4)<\/a>/gi;
    let match;
    
    while ((match = regex.exec(html)) !== null) {
      const [, href, name] = match;
      const dateMatch = name.match(/(\d{4}-\d{2}-\d{2})_(\d{2}-\d{2}-\d{2})/);
      
      recordings.push({
        id: href,
        path: basePath ? `${basePath}/${href}` : href,
        filename: name,
        size: 0, // Можно получить из отдельного запроса
        createdAt: dateMatch ? `${dateMatch[1]}T${dateMatch[2].replace(/-/g, ':')}` : '',
        streamName: basePath,
      });
    }
    
    return recordings;
  },
  
  async deleteRecording(path: string): Promise<void> {
    // Удаление через API mediamtx или прямой запрос
    await apiClient.delete(`/recordings/${path}`);
  },
  
  getRecordingUrl(path: string): string {
    return `${import.meta.env.VITE_API_BASE_URL}/recordings/${path}`;
  },
};
```

#### 5.2 Список записей
```typescript
// src/components/Recordings/RecordingsList.tsx
import React, { useEffect, useState } from 'react';
import { recordingsService } from '../../services/recordings.service';
import { Recording } from '../../types/recordings.types';
import { RecordingItem } from './RecordingItem';
import { RecordingsFilters } from './RecordingsFilters';
import { Loader } from '../UI/Loader';

export const RecordingsList: React.FC = () => {
  const [recordings, setRecordings] = useState<Recording[]>([]);
  const [loading, setLoading] = useState(true);
  const [selectedStream, setSelectedStream] = useState('');
  const [selectedDate, setSelectedDate] = useState('');
  
  const loadRecordings = async () => {
    setLoading(true);
    try {
      const data = await recordingsService.getRecordings(
        selectedStream || undefined,
        selectedDate || undefined
      );
      setRecordings(data);
    } catch (error) {
      console.error('Failed to load recordings:', error);
    } finally {
      setLoading(false);
    }
  };
  
  useEffect(() => {
    loadRecordings();
  }, [selectedStream, selectedDate]);
  
  if (loading) return <Loader />;
  
  return (
    <div className="recordings-list">
      <RecordingsFilters
        streams={['stream', 'react-stream']}
        selectedStream={selectedStream}
        selectedDate={selectedDate}
        onStreamChange={setSelectedStream}
        onDateChange={setSelectedDate}
        onRefresh={loadRecordings}
      />
      
      {recordings.length === 0 ? (
        <div className="empty">Записей не найдено</div>
      ) : (
        <ul className="recordings">
          {recordings.map((recording) => (
            <RecordingItem key={recording.id} recording={recording} />
          ))}
        </ul>
      )}
    </div>
  );
};
```

#### 5.3 Компонент записи
```typescript
// src/components/Recordings/RecordingItem.tsx
import React from 'react';
import { Recording } from '../../types/recordings.types';
import { recordingsService } from '../../services/recordings.service';

interface RecordingItemProps {
  recording: Recording;
}

export const RecordingItem: React.FC<RecordingItemProps> = ({ recording }) => {
  const [playing, setPlaying] = useState(false);
  
  const handlePlay = () => {
    setPlaying(true);
  };
  
  const handleClose = () => {
    setPlaying(false);
  };
  
  return (
    <li className="recording-item">
      <div className="recording-info">
        <div className="recording-name">📹 {recording.filename}</div>
        <div className="recording-meta">
          📅 {new Date(recording.createdAt).toLocaleString()}
        </div>
      </div>
      
      <div className="recording-actions">
        <button onClick={handlePlay}>▶️ Смотреть</button>
        <a 
          href={recordingsService.getRecordingUrl(recording.path)} 
          download
          className="button"
        >
          ⬇️ Скачать
        </a>
      </div>
      
      {playing && (
        <div className="recording-player-modal">
          <video controls autoPlay src={recordingsService.getRecordingUrl(recording.path)} />
          <button onClick={handleClose}>Закрыть</button>
        </div>
      )}
    </li>
  );
};
```

---

### Этап 6: UI/UX и стилизация (День 15-17)

#### 6.1 Базовые стили
```css
/* src/styles/variables.css */
:root {
  --color-primary: #00d9ff;
  --color-primary-hover: #00b8d4;
  --color-success: #3fb950;
  --color-error: #da3633;
  --color-warning: #d29922;
  
  --bg-primary: #1a1a2e;
  --bg-secondary: #16213e;
  --bg-tertiary: #0d1117;
  
  --text-primary: #eeeeee;
  --text-secondary: #8b949e;
  
  --border-radius: 8px;
  --transition: 0.2s ease;
}

/* src/styles/global.css */
* {
  margin: 0;
  padding: 0;
  box-sizing: border-box;
}

body {
  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, sans-serif;
  background: var(--bg-primary);
  color: var(--text-primary);
  line-height: 1.6;
}

.app {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
}
```

#### 6.2 Layout компоненты
```typescript
// src/components/Layout/Header.tsx
import React from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuthStore } from '../../store/auth.store';

export const Header: React.FC = () => {
  const { user, logout, isAuthenticated } = useAuthStore();
  const navigate = useNavigate();
  
  const handleLogout = () => {
    logout();
    navigate('/login');
  };
  
  return (
    <header className="header">
      <div className="header-logo">
        <Link to="/">📹 DVOR Stream</Link>
      </div>
      
      <nav className="header-nav">
        <Link to="/live">🔴 Live</Link>
        <Link to="/recordings">📼 Записи</Link>
        <Link to="/settings">⚙️ Настройки</Link>
      </nav>
      
      {isAuthenticated && (
        <div className="header-user">
          <span>👤 {user?.username}</span>
          <button onClick={handleLogout}>Выйти</button>
        </div>
      )}
    </header>
  );
};
```

---

### Этап 7: Настройка сервера для CORS (День 18)

#### 7.1 Обновление nginx.conf на сервере
```nginx
# /home/ilyas/nginx-proxy-manager/server/dvor-server/nginx/nginx.conf

# Добавить в http блок:
http {
    # ... существующие настройки ...
    
    # CORS для React приложения
    map $http_origin $cors_origin {
        default "";
        "~^https?://(localhost|127\\.0\\.0\\.1|87\\.76\\.15\\.163)(:[0-9]+)?$" $http_origin;
        "~^https?://.*\.yourdomain\.com$" $http_origin;
    }
    
    server {
        # ... существующие location ...
        
        # CORS preflight для всех API endpoints
        location /api/ {
            if ($request_method = 'OPTIONS') {
                add_header 'Access-Control-Allow-Origin' '$cors_origin' always;
                add_header 'Access-Control-Allow-Methods' 'GET, POST, PUT, DELETE, OPTIONS' always;
                add_header 'Access-Control-Allow-Headers' 'DNT,User-Agent,X-Requested-With,If-Modified-Since,Cache-Control,Content-Type,Range,Authorization' always;
                add_header 'Access-Control-Max-Age' '1728000' always;
                add_header 'Content-Type' 'text/plain; charset=utf-8' always;
                add_header 'Content-Length' '0' always;
                return 204;
            }
            
            # ... остальная конфигурация ...
        }
        
        # CORS для HLS
        location /hls/ {
            if ($request_method = 'OPTIONS') {
                add_header 'Access-Control-Allow-Origin' '$cors_origin' always;
                add_header 'Access-Control-Allow-Methods' 'GET, OPTIONS' always;
                add_header 'Access-Control-Allow-Headers' 'Range,Authorization' always;
                add_header 'Access-Control-Expose-Headers' 'Content-Range' always;
                add_header 'Access-Control-Max-Age' '1728000' always;
                return 204;
            }
            
            # ... остальная конфигурация ...
        }
        
        # CORS для записей
        location /recordings/ {
            if ($request_method = 'OPTIONS') {
                add_header 'Access-Control-Allow-Origin' '$cors_origin' always;
                add_header 'Access-Control-Allow-Methods' 'GET, HEAD, OPTIONS' always;
                add_header 'Access-Control-Allow-Headers' 'Authorization' always;
                add_header 'Access-Control-Max-Age' '1728000' always;
                return 204;
            }
            
            # ... остальная конфигурация ...
        }
    }
}
```

#### 7.2 Применение настроек на сервере
```bash
# На сервере (87.76.15.163)
cd /home/ilyas/nginx-proxy-manager/server/dvor-server
docker compose restart nginx

# Проверка CORS
curl -I -X OPTIONS http://87.76.15.163:8081/api/v3/paths/list \
  -H "Origin: http://localhost:5173" \
  -H "Access-Control-Request-Method: GET"
```

---

### Этап 8: Роутинг и сборка (День 19-20)

#### 8.1 Настройка роутинга
```typescript
// src/App.routes.tsx
import React from 'react';
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { ProtectedRoute } from './components/Auth/ProtectedRoute';
import { LoginPage } from './pages/LoginPage';
import { DashboardPage } from './pages/DashboardPage';
import { LivePage } from './pages/LivePage';
import { RecordingsPage } from './pages/RecordingsPage';
import { SettingsPage } from './pages/SettingsPage';

export const AppRoutes: React.FC = () => {
  return (
    <BrowserRouter>
      <Routes>
        <Route path="/login" element={<LoginPage />} />
        
        <Route
          path="/dashboard"
          element={
            <ProtectedRoute>
              <DashboardPage />
            </ProtectedRoute>
          }
        />
        
        <Route
          path="/live"
          element={
            <ProtectedRoute>
              <LivePage />
            </ProtectedRoute>
          }
        />
        
        <Route
          path="/recordings"
          element={
            <ProtectedRoute>
              <RecordingsPage />
            </ProtectedRoute>
          }
        />
        
        <Route
          path="/settings"
          element={
            <ProtectedRoute requireAdmin>
              <SettingsPage />
            </ProtectedRoute>
          }
        />
        
        <Route path="/" element={<Navigate to="/dashboard" replace />} />
        <Route path="*" element={<Navigate to="/dashboard" replace />} />
      </Routes>
    </BrowserRouter>
  );
};
```

#### 8.2 Конфигурация Vite
```typescript
// vite.config.ts
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import path from 'path';

export default defineConfig({
  plugins: [react()],
  resolve: {
    alias: {
      '@': path.resolve(__dirname, './src'),
    },
  },
  server: {
    port: 5173,
    proxy: {
      '/api': {
        target: 'http://87.76.15.163:8081',
        changeOrigin: true,
      },
      '/hls': {
        target: 'http://87.76.15.163:8081',
        changeOrigin: true,
      },
      '/recordings': {
        target: 'http://87.76.15.163:8081',
        changeOrigin: true,
      },
    },
  },
  build: {
    outDir: 'dist',
    sourcemap: true,
  },
});
```

---

## 🔐 Безопасность

### 1. HTTPS (рекомендуется)
```bash
# На сервере с nginx-proxy-manager
# Создать SSL сертификат через Let's Encrypt
# Перенаправить HTTP на HTTPS
```

### 2. Хранение токенов
```typescript
// Использовать httpOnly куки вместо localStorage
// Или зашифровать токен перед сохранением
```

### 3. Rate limiting
```nginx
# В nginx.conf
limit_req_zone $binary_remote_addr zone=api_limit:10m rate=10r/s;

location /api/ {
    limit_req zone=api_limit burst=20 nodelay;
    # ...
}
```

---

## 📦 Развертывание

### Production сборка
```bash
# Сборка приложения
npm run build

# Предпросмотр сборки
npm run preview

# Деплой на сервер
scp -r dist/* user@87.76.15.163:/var/www/react-app/
```

### Docker контейнеризация
```dockerfile
# Dockerfile
FROM node:20-alpine as build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM nginx:alpine
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

---

## 📝 Чек-лист перед запуском

- [ ] Настроен CORS на сервере
- [ ] Проверена авторизация с разными пользователями
- [ ] HLS поток работает в разных браузерах
- [ ] Записи загружаются и воспроизводятся
- [ ] Обработаны все ошибки сети
- [ ] Есть индикаторы загрузки
- [ ] Адаптивный дизайн для мобильных
- [ ] Логи ошибок отправляются на сервер
- [ ] Настроен HTTPS
- [ ] Проведено тестирование производительности

---

## 🔗 Полезные ссылки

- [MediaMTX API Documentation](https://mediamtx.org/docs/references/control-api-reference)
- [HLS.js API](https://github.com/video-dev/hls.js/blob/master/docs/API.md)
- [React Router Documentation](https://reactrouter.com/)
- [Zustand Documentation](https://zustand-demo.pmnd.rs/)
- [Axios Documentation](https://axios-http.com/)

---

## 📞 Контакты

**Сервер:** `http://87.76.15.163:8081`

**API Endpoints:**
- `/api/v3/paths/list` - Список путей
- `/api/v3/paths/get?name=stream` - Статус пути
- `/hls/stream.m3u8` - HLS поток
- `/recordings/` - Записи

**Учетные данные:**
- Admin: `admin` / `admin123`
- User: `user` / `user123`

# 📱 Руководство по интеграции API мобильного приложения (Training App)

Данный документ содержит полное описание REST API для интеграции мобильного приложения (клиенты, тренеры, клубы) с бэкендом: авторизация, каталог клубов и тренеров, гибкая запись на тренировки с учетом рабочих часов и перерывов (отдыха), управление расписанием тренера, QR чек-ин и социальная лента.

---

## 🌐 Общие положения

- **Базовый URL:** `https://your-domain.com/api/v1` (в dev-окружении: `http://localhost:8000/api/v1`)
- **Формат данных:** `application/json`
- **Заголовки запроса:**
  ```http
  Accept: application/json
  Content-Type: application/json
  Authorization: Bearer <sanctum_token>
  ```
- **Стандартный ответ с ошибкой:**
  ```json
  {
    "message": "Описание ошибки",
    "errors": {
      "field_name": ["Сообщение валидации"]
    }
  }
  ```

---

## 1. 🔐 Аутентификация и профиль

### 1.1. Вход (`POST /auth/login`)
**Тело запроса:**
```json
{
  "email": "client@example.com",
  "password": "secretPassword123",
  "device_name": "iPhone 15 Pro"
}
```
**Ответ (200 OK):**
```json
{
  "token": "1|abc1234567890...",
  "user": {
    "id": 14,
    "name": "Алексей Иванов",
    "email": "client@example.com",
    "role": "client",
    "phone": "+7 999 123-45-67",
    "avatar_url": "https://...",
    "created_at": "2026-10-09T10:00:00.000000Z"
  }
}
```

### 1.2. Регистрация клиента (`POST /auth/register`)
**Тело запроса:**
```json
{
  "name": "Дмитрий Смирнов",
  "email": "dmitry@example.com",
  "password": "Password123!",
  "password_confirmation": "Password123!",
  "phone": "+7 912 345-67-89",
  "role": "client",
  "device_name": "Pixel 8"
}
```
**Ответ (201 Created):** возвращает `token` и объект `user`.

---

## 2. 🏋️ Клубы и тренеры

### 2.1. Список фитнес-клубов (`GET /clubs`)
**Параметры query:**
- `city` (string, опционально) — фильтр по городу.
- `search` (string, опционально) — поиск по названию/адресу.

**Ответ (200 OK):**
```json
{
  "data": [
    {
      "id": 1,
      "name": "Titan Gym & Crossfit",
      "city": "Москва",
      "address": "ул. Спортивная, д. 10",
      "phone": "+7 (495) 100-20-30",
      "rating": 4.9,
      "trainers_count": 8,
      "logo_url": "https://..."
    }
  ]
}
```

### 2.2. Список тренеров (`GET /trainers`)
**Параметры query:**
- `club_id` (int, опционально) — фильтр по клубу.
- `specialization` (string, опционально) — фильтр по направлению (`Crossfit`, `Boxing`, `Fitness`, `Yoga`).

**Ответ (200 OK):**
```json
{
  "data": [
    {
      "id": 5,
      "name": "Илья Кузнецов",
      "specialization": "Силовой тренинг / Crossfit",
      "experience_years": 7,
      "price_per_hour": 2500,
      "rating": 4.95,
      "club": {
        "id": 1,
        "name": "Titan Gym & Crossfit"
      }
    }
  ]
}
```

---

## 3. 📅 Запись на тренировки и доступные слоты

### 3.1. Получение доступных временных слотов тренера (`GET /trainers/{trainer_id}/available-slots`)
> 💡 **Ключевой метод:** Возвращает все интервалы расписания тренера на выбранную дату с автоматической проверкой на:
> 1. Занятые места (сравнение `booked_count` и `max_clients`).
> 2. Перерывы/отпуск тренера (`TrainerBreak` - диапазон отдыха).
> 3. Прошедшее время (если выбран сегодняшний день).

**Параметры query:**
- `date` (string, обязательный) — формат `YYYY-MM-DD` (например, `2026-10-15`).

**Пример запроса:**
```http
GET /api/v1/trainers/5/available-slots?date=2026-10-15
Authorization: Bearer <token>
```

**Ответ (200 OK):**
```json
{
  "trainer": {
    "id": 5,
    "name": "Илья Кузнецов",
    "club_name": "Titan Gym & Crossfit"
  },
  "date": "2026-10-15",
  "day_of_week": "thursday",
  "slots": [
    {
      "schedule_id": 42,
      "start_time": "10:00",
      "end_time": "11:00",
      "max_clients": 1,
      "booked_count": 0,
      "remaining_slots": 1,
      "is_available": true,
      "unavailable_reason": null
    },
    {
      "schedule_id": 43,
      "start_time": "13:00",
      "end_time": "14:00",
      "max_clients": 1,
      "booked_count": 0,
      "remaining_slots": 0,
      "is_available": false,
      "unavailable_reason": "trainer_on_break",
      "break_title": "Обеденный перерыв / Отдых"
    },
    {
      "schedule_id": 44,
      "start_time": "18:00",
      "end_time": "19:00",
      "max_clients": 1,
      "booked_count": 1,
      "remaining_slots": 0,
      "is_available": false,
      "unavailable_reason": "fully_booked"
    }
  ]
}
```

### 3.2. Создание записи клиентом (`POST /bookings`)
**Тело запроса:**
```json
{
  "trainer_id": 5,
  "schedule_id": 42,
  "date": "2026-10-15",
  "notes": "Первая тренировка, хочу размять спину"
}
```

**Ответ (201 Created):**
```json
{
  "message": "Вы успешно записались на тренировку!",
  "booking": {
    "id": 105,
    "date": "2026-10-15",
    "start_time": "10:00",
    "end_time": "11:00",
    "status": "confirmed",
    "trainer": {
      "id": 5,
      "name": "Илья Кузнецов"
    },
    "club": {
      "id": 1,
      "name": "Titan Gym & Crossfit"
    }
  }
}
```

## 4. ⏱️ Дедлайн-сетка графика приема тренера (Weekly Deadline Grid)

Специальный раздел API для мобильного приложения тренера, позволяющий редактировать график в формате интерактивной недельной сетки тайм-слотов (пн-вс) с гибкой настройкой дедлайнов закрытия записи (cutoff deadline), цены и лимитов мест.

### 4.1. Получение полной дедлайн-сетки тренера (`GET /trainer/schedule/grid`)
Возвращает структурированную матрицу дней недели (`mon`..`sun`) и временных слотов с текущими статусами активности, ценами и дедлайнами записи:

```http
GET /api/v1/trainer/schedule/grid
Authorization: Bearer <trainer_token>
```

**Ответ (200 OK):**
```json
{
  "success": true,
  "trainer": {
    "id": 5,
    "name": "Илья Кузнецов",
    "default_price": 2500.0
  },
  "time_intervals": [
    { "start": "07:00", "end": "08:00" },
    { "start": "08:00", "end": "09:00" },
    { "start": "09:00", "end": "10:00" },
    { "start": "10:00", "end": "11:00" },
    { "start": "11:00", "end": "12:00" },
    { "start": "12:00", "end": "13:00" },
    { "start": "13:00", "end": "14:00" },
    { "start": "14:00", "end": "15:00" },
    { "start": "15:00", "end": "16:00" },
    { "start": "16:00", "end": "17:00" },
    { "start": "17:00", "end": "18:00" },
    { "start": "18:00", "end": "19:00" },
    { "start": "19:00", "end": "20:00" },
    { "start": "20:00", "end": "21:00" },
    { "start": "21:00", "end": "22:00" }
  ],
  "days": [
    {
      "day_key": "mon",
      "day_name": "Понедельник",
      "active_slots_count": 4,
      "slots": [
        {
          "id": 42,
          "day_of_week": "mon",
          "start_time": "09:00",
          "end_time": "10:00",
          "is_active": true,
          "deadline_hours": 2,
          "price": 2500,
          "max_slots": 1,
          "slot_type": "personal",
          "title": "Персональная тренировка"
        },
        {
          "id": null,
          "day_of_week": "mon",
          "start_time": "13:00",
          "end_time": "14:00",
          "is_active": false,
          "deadline_hours": 2,
          "price": 2500,
          "max_slots": 1,
          "slot_type": "personal",
          "title": "Персональная тренировка"
        }
      ]
    }
  ],
  "stats": {
    "total_active_slots": 24,
    "default_deadline_hours": 2
  }
}
```

### 4.2. Пакетное сохранение / синхронизация сетки (`POST /trainer/schedule/grid/bulk-sync`)
Позволяет приложению сохранить сразу все отредактированные ячейки сетки за один сетевой запрос:

**Тело запроса:**
```json
{
  "slots": [
    {
      "day_of_week": "mon",
      "start_time": "09:00",
      "end_time": "10:00",
      "is_active": true,
      "deadline_hours": 3,
      "price": 2500,
      "max_slots": 1,
      "slot_type": "personal",
      "title": "Индивидуальное занятие"
    },
    {
      "day_of_week": "mon",
      "start_time": "10:00",
      "end_time": "11:00",
      "is_active": true,
      "deadline_hours": 3,
      "price": 2500,
      "max_slots": 1,
      "slot_type": "personal",
      "title": "Индивидуальное занятие"
    },
    {
      "day_of_week": "wed",
      "start_time": "18:00",
      "end_time": "19:00",
      "is_active": true,
      "deadline_hours": 4,
      "price": 1800,
      "max_slots": 4,
      "slot_type": "group",
      "title": "Мини-группа Crossfit"
    }
  ]
}
```

### 4.3. Быстрое переключение одного слота в сетке (`POST /trainer/schedule/grid/toggle-slot`)
Идеально для нажатия по ячейке тайм-слота в мобильном интерфейсе:

**Тело запроса:**
```json
{
  "day_of_week": "fri",
  "start_time": "15:00",
  "end_time": "16:00",
  "is_active": true,
  "deadline_hours": 2,
  "price": 2500,
  "max_slots": 1
}
```

### 4.4. Массовая установка дедлайна записи (`PUT /trainer/schedule/grid/deadline`)
Устанавливает дедлайн закрытия записи (например, *«за 2 часа до начала»* или *«за 6 часов до начала»*) для всех или выбранных дней:

**Тело запроса:**
```json
{
  "deadline_hours": 3,
  "day_of_week": "all"
}
```

---

## 5. 🛑 Управление диапазонами отдыха и перерывами тренера

Доступно пользователям с ролью `trainer` или `manager`.

### 5.1. Получение списка перерывов тренера (`GET /trainer/breaks`)
```http
GET /api/v1/trainer/breaks
Authorization: Bearer <trainer_token>
```

**Ответ (200 OK):**
```json
{
  "data": [
    {
      "id": 12,
      "title": "Ежедневный перерыв на обед",
      "type": "daily_recurring",
      "start_time": "13:00",
      "end_time": "14:00",
      "day_of_week": null,
      "starts_at": null,
      "ends_at": null
    },
    {
      "id": 15,
      "title": "Семинар по тяжелой атлетике",
      "type": "date_range",
      "start_time": null,
      "end_time": null,
      "day_of_week": null,
      "starts_at": "2026-10-20T08:00:00.000000Z",
      "ends_at": "2026-10-22T20:00:00.000000Z"
    }
  ]
}
```

### 4.2. Добавление перерыва / диапазона отдыха (`POST /trainer/breaks`)
**Вариант А: Разовый отпуск / диапазон дат (`date_range`)**
```json
{
  "title": "Отпуск",
  "type": "date_range",
  "starts_at": "2026-10-25 00:00:00",
  "ends_at": "2026-10-31 23:59:59"
}
```

**Вариант Б: Ежедневный регулярный перерыв (`daily_recurring`)**
```json
{
  "title": "Обеденный отдых",
  "type": "daily_recurring",
  "start_time": "13:00",
  "end_time": "14:00"
}
```

**Вариант В: Еженедельный перерыв в определенный день (`weekly_recurring`)**
```json
{
  "title": "Методический день (без клиентов)",
  "type": "weekly_recurring",
  "day_of_week": "wednesday",
  "start_time": "09:00",
  "end_time": "18:00"
}
```

### 4.3. Редактирование / удаление перерыва
- `PUT /trainer/breaks/{id}` — обновление параметров диапазона.
- `DELETE /trainer/breaks/{id}` — удаление перерыва (слоты снова становятся доступны).

### 4.4. Редактирование слотов рабочего графика (`POST /trainer/schedule`)
Позволяет тренеру создавать и обновлять свои рабочие слоты по дням недели:
```json
{
  "club_id": 1,
  "day_of_week": "monday",
  "start_time": "09:00",
  "end_time": "10:00",
  "max_clients": 1
}
```

---

## 5. 📲 QR-код и фиксация посещаемости (Check-in)

### 5.1. Сканирование QR-кода тренером / администратором (`POST /trainer/checkin`)
**Тело запроса:**
```json
{
  "booking_id": 105,
  "qr_payload": "BOOKING_SECURE_TOKEN_105"
}
```
**Ответ (200 OK):**
```json
{
  "message": "Посещение успешно зафиксировано!",
  "booking_id": 105,
  "status": "completed",
  "attended_at": "2026-10-15T10:05:22.000000Z"
}
```

---

## 6. 💬 Сообщество: Лента постов и лайки

### 6.1. Получение ленты постов (`GET /posts`)
**Параметры query:**
- `category` (`workout`, `nutrition`, `motivation`, `question`, опционально)
- `search` (поиск по тексту)
- `page` (пагинация)

**Ответ (200 OK):**
```json
{
  "data": [
    {
      "id": 3,
      "title": "Новый личный рекорд в становой тяге! 210 кг",
      "body": "Сегодня после программы тренировок с тренером взяли новый вес...",
      "category": "workout",
      "image_url": "https://...",
      "likes_count": 19,
      "is_liked_by_me": true,
      "is_pinned": true,
      "created_at": "2026-10-09T12:00:00.000000Z",
      "author": {
        "id": 8,
        "name": "Михаил Сидоров",
        "avatar_url": "https://..."
      }
    }
  ]
}
```

### 6.2. Публикация нового поста (`POST /posts`)
> ⚠️ Все новые посты поступают в статус `pending` на модерацию в панель супер-администратора перед публичным отображением.

**Тело запроса:**
```json
{
  "title": "Правильное восстановление после высокоинтенсивного кардио",
  "body": "Делюсь своим опытом и советами по гидратации и сну...",
  "category": "workout",
  "image_url": "https://..."
}
```
**Ответ (201 Created):**
```json
{
  "message": "Пост отправлен на модерацию. Он появится в ленте после быстрой проверки!",
  "post": {
    "id": 14,
    "status": "pending"
  }
}
```

### 6.3. Лайк / Дизлайк (`POST /posts/{id}/like`)
**Ответ (200 OK):**
```json
{
  "liked": true,
  "likes_count": 20
}
```

---

## 7. 🚀 Рекомендации по интеграции в Flutter / React Native

1. **State Management для календаря:** При переключении даты в календаре клиента вызывайте `GET /trainers/{id}/available-slots?date={selectedDate}`.
2. **Отрисовка UI слотов:**
   - Если `is_available === true` ➡️ активная кнопка (зеленый/синий бейдж).
   - Если `unavailable_reason === 'trainer_on_break'` ➡️ серый бейдж с замочком или подписью `"Отдых / Перерыв"`.
   - Если `unavailable_reason === 'fully_booked'` ➡️ серый бейдж `"Занято"`.
3. **Обработка сетевых кодов:**
   - При `401 Unauthorized` перенаправляйте на экран логина с очисткой токена.
   - При `422 Unprocessable Content` с кодом `TRAINER_ON_BREAK` показывайте Toast: *"Тренер находится на перерыве в это время. Пожалуйста, выберите другой слот"*.

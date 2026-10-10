# TrainBook — Flutter Training Booking App

> Кроссплатформенное приложение для записи на тренировки с брутализм-дизайном

## 🎨 Дизайн

- **Стиль**: Брутализм (black & white, thick borders, no border-radius)
- **Шрифты**: Space Grotesk + IBM Plex Mono  
- **Темы**: Тёмная / Светлая (переключение в настройках)
- **Акцент**: #FF3B00 (оранжево-красный для CTA)

## 👥 Роли

| Роль | Возможности |
|------|-------------|
| **Админ** 👑 | Создание/управление клубами, привязка тренеров, прайс-лист |
| **Тренер** 🏋️ | Расписание, посещаемость, QR-код, прайс, история |
| **Клиент** 🏃 | Каталог, запись, QR-сканер, отзывы, история |

## 🚀 Быстрый старт

### 1. Установка Flutter

```bash
# Скачайте Flutter SDK: https://flutter.dev/docs/get-started/install
# Или используйте FVM: https://fvm.app
```

### 2. Firebase настройка

```bash
# Установите Firebase CLI
npm install -g firebase-tools
dart pub global activate flutterfire_cli

# Войдите и настройте проект
firebase login
flutterfire configure
```

> ⚠️ После `flutterfire configure` файл `lib/firebase_options.dart` будет перезаписан с реальными значениями

### 3. Firestore правила безопасности

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read their own profile
    match /users/{userId} {
      allow read: if request.auth.uid == userId;
      allow write: if request.auth.uid == userId;
    }
    
    // Clubs — admin can write, authenticated users can read
    match /clubs/{clubId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin' &&
        resource.data.adminId == request.auth.uid;
      allow create: if request.auth != null &&
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    
    // Trainers — trainers can write their own, all authenticated can read
    match /trainers/{trainerId} {
      allow read: if request.auth != null;
      allow write: if request.auth.uid == trainerId;
    }
    
    // Bookings — client creates, trainer and client can read own
    match /bookings/{bookingId} {
      allow read: if request.auth.uid == resource.data.clientId || 
                     request.auth.uid == resource.data.trainerId;
      allow create: if request.auth != null;
      allow update: if request.auth.uid == resource.data.clientId || 
                       request.auth.uid == resource.data.trainerId;
    }
  }
}
```

### 4. Запуск

```bash
flutter pub get
flutter run
```

## 📁 Структура проекта

```
lib/
├── core/
│   ├── theme/          # Brutalist theme (light/dark)
│   ├── router/         # go_router routes
│   ├── providers/      # Auth providers
│   └── constants/      # Enums
├── features/
│   ├── auth/           # Login, Register, Splash
│   ├── admin/          # Club management
│   ├── trainer/        # Schedule, attendance, QR, pricelist
│   ├── client/         # Booking, QR scanner, bookings list
│   ├── catalog/        # City catalog, club/trainer profiles
│   ├── health/         # КБЖУ, recipes, pedometer
│   ├── home/           # Role-based dashboards
│   └── settings/       # Profile, theme, account
└── shared/
    ├── models/         # AppUser, Club, Trainer, Booking
    ├── services/       # Firebase services
    └── widgets/        # Shared UI components
```

## 🔑 Ключевые фичи

- ✅ Запись на тренировки (3 шага: дата → услуга → подтверждение)
- ✅ QR-код тренера + сканер для клиентов
- ✅ КБЖУ калькулятор (Mifflin-St Jeor) + рецепты (6+ шт)
- ✅ Шагомер с подсчётом калорий (сброс в полночь)
- ✅ Посещаемость + комментарии тренера
- ✅ История тренировок (3 вкладки)
- ✅ Оценки и отзывы (звёзды + текст)
- ✅ Каталог по городам + фильтр по виду спорта
- ✅ Управление клубами (создание, обложка, спорт, тренеры)
- ✅ Расписание тренера (по дням, слоты времени)
- ✅ Прайс-лист (реордер, CRUD)
- ✅ Тёмная/светлая тема

## 🔧 Зависимости

| Пакет | Назначение |
|-------|-----------|
| `flutter_riverpod` | State management |
| `go_router` | Navigation |
| `firebase_*` | Auth, Firestore, Storage, FCM |
| `qr_flutter` + `mobile_scanner` | QR генерация и сканирование |
| `pedometer` | Шагомер |
| `table_calendar` | Выбор даты |
| `fl_chart` | Графики |
| `flutter_animate` | Анимации |
| `google_fonts` | Space Grotesk, IBM Plex Mono |

## ❗️ Перед деплоем

1. Настройте Firebase через `flutterfire configure`
2. Добавьте `google-services.json` в `android/app/`
3. Добавьте `GoogleService-Info.plist` в `ios/Runner/`
4. Настройте Firestore Security Rules (см. выше)
5. Настройте Firebase Storage Rules
6. Добавьте шрифты в `assets/fonts/` или используйте GoogleFonts (уже настроен)

## 🎯 Следующие шаги (Phase 2)

- [ ] ЮKassa интеграция для оплаты
- [ ] Push-уведомления (Firebase Messaging)
- [ ] Admin: привязка тренеров поиском по email
- [ ] Расширенная статистика для тренеров
- [ ] Уведомления о записи и напоминания
- [ ] Онбординг для новых пользователей

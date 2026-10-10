# 📱 Руководство по интеграции Flutter (Dart) с Laravel API

> Полная инструкция по переходу и подключению мобильного приложения Flutter к бэкенду Laravel 11 (REST API v1 + Sanctum + QR Check-in).

---

## 📋 Содержание

1. [Архитектура интеграции](#1-архитектура-интеграции)
2. [Настройка зависимостей (`pubspec.yaml`)](#2-настройка-зависимостей-pubspecyaml)
3. [Структура Flutter проекта](#3-структура-flutter-проекта)
4. [Модели данных (Dart Data Models)](#4-модели-данных-dart-data-models)
5. [Сетевой слой (Dio + Sanctum Token Interceptor)](#5-сетевой-слой-dio--sanctum-token-interceptor)
6. [Сервисы и Репозитории API](#6-сервисы-и-репозитории-api)
   - [AuthService](#61-authservice-авторизация-и-профиль)
   - [ClubService](#62-clubservice-каталог-клубов)
   - [BookingService](#63-bookingservice-бронирование)
   - [TrainerService](#64-trainerservice-расписание-и-прайс-лист)
   - [AttendanceService & QR Check-in](#65-attendanceservice--qr-check-in)
   - [ReviewService](#66-reviewservice-отзывы)
7. [Реализация QR-модулей во Flutter](#7-реализация-qr-модулей-во-flutter)
   - [Генерация QR-кода](#71-генерация-qr-кода)
   - [Сканирование QR-кода камерой](#72-сканирование-qr-кода-камерой)
8. [Ролевая навигация (Client vs Trainer)](#8-ролевая-навигация-client-vs-trainer)
9. [Сводная таблица REST API эндпоинтов](#9-сводная-таблица-rest-api-эндпоинтов)

---

## 1. Архитектура интеграции

В мобильном приложении Flutter работают две основные роли:
- **`client` (Клиент)**: просмотр каталога клубов, тренеров, запись на тренировки, получение билета с QR-кодом для чекина, оставление отзывов.
- **`trainer` (Тренер)**: управление своим расписанием, прайс-листом, отображение своего персонального QR-кода, сканирование QR-кодов клиентов для подтверждения посещения.

```
┌────────────────────────────────────────────────────────┐
│                   Flutter Mobile App                   │
│                                                        │
│  ┌───────────────────────┐  ┌───────────────────────┐  │
│  │   Интерфейс Клиента   │  │   Интерфейс Тренера   │  │
│  │   (Каталог, Записи,   │  │ (Расписание, Мой QR,  │  │
│  │     QR-билет)         │  │     Сканер чекина)    │  │
│  └───────────┬───────────┘  └───────────┬───────────┘  │
│              │                          │              │
│              └────────────┬─────────────┘              │
│                           │                            │
│             ┌─────────────▼─────────────┐              │
│             │ Dio Client + Interceptors │              │
│             │ (Bearer Token Auth Header)│              │
│             └─────────────┬─────────────┘              │
└───────────────────────────┼────────────────────────────┘
                            │ HTTPS JSON Requests
                            ▼
┌────────────────────────────────────────────────────────┐
│                   Laravel 11 Backend                   │
│               https://your-domain.com/api/v1           │
└────────────────────────────────────────────────────────┘
```

---

## 2. Настройка зависимостей (`pubspec.yaml`)

Добавьте следующие пакеты в ваш `pubspec.yaml`:

```yaml
name: training_app
description: "Mobile Client & Trainer App"
publish_to: "none"
version: 1.0.0+1

environment:
  sdk: ^3.5.0

dependencies:
  flutter:
    sdk: flutter

  # Сеть и работа с API
  dio: ^5.4.3+1

  # Безопасное хранение токенов авторизации
  flutter_secure_storage: ^9.0.0

  # Работа с QR-кодами
  qr_flutter: ^4.1.0        # Генерация QR
  mobile_scanner: ^5.1.0    # Сканирование камерой

  # Управление состоянием (выберите удобный, например Flutter BLoC / Provider / Riverpod)
  flutter_bloc: ^8.1.5

  # Утилиты
  intl: ^0.19.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0
```

---

## 3. Структура Flutter проекта

Рекомендуемая архитектура каталогов для удобной поддержки:

```
lib/
├── core/
│   ├── api/
│   │   ├── api_client.dart          # Конфигурация Dio, baseUrl, интерцепторы
│   │   ├── api_endpoints.dart       # Константы эндпоинтов API
│   │   └── api_exception.dart       # Обработка сетевых ошибок (401, 403, 422, 500)
│   ├── storage/
│   │   └── secure_storage_service.dart # Чтение и запись Sanctum Bearer токена
│   └── theme/
│       └── app_theme.dart
├── data/
│   ├── models/
│   │   ├── user_model.dart
│   │   ├── club_model.dart
│   │   ├── trainer_profile_model.dart
│   │   ├── schedule_model.dart
│   │   ├── booking_model.dart
│   │   └── attendance_log_model.dart
│   └── services/
│       ├── auth_service.dart
│       ├── club_service.dart
│       ├── booking_service.dart
│       ├── trainer_service.dart
│       ├── attendance_service.dart
│       └── review_service.dart
└── presentation/
    ├── auth/
    │   ├── login_screen.dart
    │   └── register_screen.dart
    ├── client/
    │   ├── clubs_list_screen.dart
    │   ├── club_detail_screen.dart
    │   ├── booking_screen.dart
    │   └── client_qr_ticket_screen.dart
    ├── trainer/
    │   ├── trainer_schedule_screen.dart
    │   ├── trainer_qr_display_screen.dart
    │   └── trainer_scanner_screen.dart
    └── profile/
        └── profile_screen.dart
```

---

## 4. Модели данных (Dart Data Models)

### `lib/data/models/user_model.dart`

```dart
class UserModel {
  final int id;
  final String name;
  final String email;
  final String role; // 'client' | 'trainer' | 'club_manager' | 'super_admin'
  final String? phone;
  final String? avatar;
  final String? birthDate;
  final String? gender;
  final Map<String, dynamic>? healthData;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.avatar,
    this.birthDate,
    this.gender,
    this.healthData,
  });

  bool get isTrainer => role == 'trainer';
  bool get isClient => role == 'client';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      role: json['role'] as String? ?? 'client',
      phone: json['phone'] as String?,
      avatar: json['avatar'] as String?,
      birthDate: json['birth_date'] as String?,
      gender: json['gender'] as String?,
      healthData: json['health_data'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role,
    'phone': phone,
    'avatar': avatar,
    'birth_date': birthDate,
    'gender': gender,
    'health_data': healthData,
  };
}
```

### `lib/data/models/club_model.dart`

```dart
class ClubModel {
  final int id;
  final String name;
  final String slug;
  final String sportType;
  final String address;
  final String city;
  final String? description;
  final String? phone;
  final String? email;
  final String? coverImage;
  final String? logo;
  final String primaryColor;
  final String accentColor;
  final double rating;
  final int reviewsCount;
  final List<String> amenities;

  ClubModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.sportType,
    required this.address,
    required this.city,
    this.description,
    this.phone,
    this.email,
    this.coverImage,
    this.logo,
    this.primaryColor = '#1A1A2E',
    this.accentColor = '#E94560',
    this.rating = 0.0,
    this.reviewsCount = 0,
    this.amenities = const [],
  });

  factory ClubModel.fromJson(Map<String, dynamic> json) {
    return ClubModel(
      id: json['id'] as int,
      name: json['name'] as String,
      slug: json['slug'] as String,
      sportType: json['sport_type'] as String? ?? 'fitness',
      address: json['address'] as String,
      city: json['city'] as String,
      description: json['description'] as String?,
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      coverImage: json['cover_image'] as String?,
      logo: json['logo'] as String?,
      primaryColor: json['primary_color'] as String? ?? '#1A1A2E',
      accentColor: json['accent_color'] as String? ?? '#E94560',
      rating: double.tryParse(json['rating'].toString()) ?? 0.0,
      reviewsCount: json['reviews_count'] as int? ?? 0,
      amenities: json['amenities'] != null ? List<String>.from(json['amenities']) : [],
    );
  }
}
```

### `lib/data/models/booking_model.dart`

```dart
class BookingModel {
  final int id;
  final int clientId;
  final int trainerId;
  final int? scheduleId;
  final int clubId;
  final DateTime bookedAt;
  final String status; // 'pending' | 'confirmed' | 'completed' | 'cancelled'
  final String? qrCodeValue; // UUID для QR-чекина
  final double? price;
  final DateTime? checkedInAt;

  BookingModel({
    required this.id,
    required this.clientId,
    required this.trainerId,
    this.scheduleId,
    required this.clubId,
    required this.bookedAt,
    required this.status,
    this.qrCodeValue,
    this.price,
    this.checkedInAt,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'] as int,
      clientId: json['client_id'] as int,
      trainerId: json['trainer_id'] as int,
      scheduleId: json['schedule_id'] as int?,
      clubId: json['club_id'] as int,
      bookedAt: DateTime.parse(json['booked_at']),
      status: json['status'] as String? ?? 'pending',
      qrCodeValue: json['qr_code_value'] as String?,
      price: json['price'] != null ? double.tryParse(json['price'].toString()) : null,
      checkedInAt: json['checked_in_at'] != null ? DateTime.parse(json['checked_in_at']) : null,
    );
  }
}
```

---

## 5. Сетевой слой (Dio + Sanctum Token Interceptor)

### `lib/core/api/api_client.dart`

```dart
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiClient {
  // Укажите адрес вашего сервера VPS
  static const String baseUrl = 'https://your-domain.com/api/v1';
  
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  late final Dio dio;

  ApiClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: 'sanctum_token');
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (DioException error, handler) async {
          if (error.response?.statusCode == 401) {
            // Токен невалиден или пользователь разлогинен
            await _storage.delete(key: 'sanctum_token');
          }
          return handler.next(error);
        },
      ),
    );
  }

  Future<void> saveToken(String token) async {
    await _storage.write(key: 'sanctum_token', value: token);
  }

  Future<void> clearToken() async {
    await _storage.delete(key: 'sanctum_token');
  }

  Future<String?> getToken() async {
    return await _storage.read(key: 'sanctum_token');
  }
}
```

---

## 6. Сервисы и Репозитории API

### 6.1. `AuthService`: Авторизация и профиль

```dart
import 'package:dio/dio.dart';
import '../../core/api/api_client.dart';
import '../models/user_model.dart';

class AuthService {
  final ApiClient apiClient;

  AuthService({required this.apiClient});

  // Вход
  Future<UserModel> login({required String email, required String password}) async {
    final response = await apiClient.dio.post('/auth/login', data: {
      'email': email,
      'password': password,
      'device': 'mobile_app',
    });

    final token = response.data['token'] as String;
    await apiClient.saveToken(token);

    return UserModel.fromJson(response.data['user']);
  }

  // Регистрация (клиент или тренер)
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String role, // 'client' | 'trainer'
    String? phone,
  }) async {
    final response = await apiClient.dio.post('/auth/register', data: {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': password,
      'role': role,
      'phone': phone,
    });

    final token = response.data['token'] as String;
    await apiClient.saveToken(token);

    return UserModel.fromJson(response.data['user']);
  }

  // Получить текущего авторизованного пользователя
  Future<UserModel> getMe() async {
    final response = await apiClient.dio.get('/auth/me');
    return UserModel.fromJson(response.data);
  }

  // Выход
  Future<void> logout() async {
    try {
      await apiClient.dio.post('/auth/logout');
    } finally {
      await apiClient.clearToken();
    }
  }

  // Обновление профиля
  Future<UserModel> updateProfile({
    String? name,
    String? phone,
    String? birthDate,
    String? gender,
    Map<String, dynamic>? healthData,
  }) async {
    final response = await apiClient.dio.put('/auth/me', data: {
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (birthDate != null) 'birth_date': birthDate,
      if (gender != null) 'gender': gender,
      if (healthData != null) 'health_data': healthData,
    });
    return UserModel.fromJson(response.data);
  }
}
```

---

### 6.2. `ClubService`: Каталог клубов

```dart
import '../../core/api/api_client.dart';
import '../models/club_model.dart';

class ClubService {
  final ApiClient apiClient;

  ClubService({required this.apiClient});

  Future<List<ClubModel>> getClubs({String? city, String? sportType, String? search}) async {
    final response = await apiClient.dio.get('/clubs', queryParameters: {
      if (city != null) 'city': city,
      if (sportType != null) 'sport_type': sportType,
      if (search != null) 'search': search,
    });

    final List items = response.data['data'] as List;
    return items.map((json) => ClubModel.fromJson(json)).toList();
  }

  Future<ClubModel> getClubBySlug(String slug) async {
    final response = await apiClient.dio.get('/clubs/$slug');
    return ClubModel.fromJson(response.data);
  }
}
```

---

### 6.3. `BookingService`: Бронирование

```dart
import '../../core/api/api_client.dart';
import '../models/booking_model.dart';

class BookingService {
  final ApiClient apiClient;

  BookingService({required this.apiClient});

  // Получить список бронирований текущего пользователя
  Future<List<BookingModel>> getMyBookings() async {
    final response = await apiClient.dio.get('/bookings');
    final List list = response.data['data'] as List;
    return list.map((json) => BookingModel.fromJson(json)).toList();
  }

  // Создать бронирование тренировки (клиент)
  Future<BookingModel> createBooking({
    required int trainerId,
    required String bookedAt, // '2026-10-15 14:00:00'
    int? scheduleId,
    String? notes,
  }) async {
    final response = await apiClient.dio.post('/bookings', data: {
      'trainer_id': trainerId,
      'booked_at': bookedAt,
      if (scheduleId != null) 'schedule_id': scheduleId,
      if (notes != null) 'notes': notes,
    });

    return BookingModel.fromJson(response.data);
  }

  // Отмена записи
  Future<BookingModel> cancelBooking(int bookingId) async {
    final response = await apiClient.dio.put('/bookings/$bookingId/cancel');
    return BookingModel.fromJson(response.data['booking']);
  }
}
```

---

### 6.4. `TrainerService`: Расписание и прайс-лист

```dart
import '../../core/api/api_client.dart';

class TrainerService {
  final ApiClient apiClient;

  TrainerService({required this.apiClient});

  // Получить расписание тренера
  Future<List<dynamic>> getMySchedule() async {
    final response = await apiClient.dio.get('/trainer/schedule');
    return response.data as List;
  }

  // Добавить слот в расписание
  Future<dynamic> createScheduleSlot({
    required String title,
    required String startTime,
    required String endTime,
    String? dayOfWeek, // 'mon', 'tue', ...
    String? date,
    int maxSlots = 1,
    double? price,
  }) async {
    final response = await apiClient.dio.post('/trainer/schedule', data: {
      'title': title,
      'start_time': startTime,
      'end_time': endTime,
      if (dayOfWeek != null) 'day_of_week': dayOfWeek,
      if (date != null) 'date': date,
      'max_slots': maxSlots,
      if (price != null) 'price': price,
    });
    return response.data;
  }

  // Получить постоянный QR-токен тренера
  Future<String> getMyQrToken() async {
    final response = await apiClient.dio.get('/trainer/qr');
    return response.data['qr_token'] as String;
  }

  // Обновить QR-токен тренера
  Future<String> refreshMyQrToken() async {
    final response = await apiClient.dio.post('/trainer/qr/refresh');
    return response.data['qr_token'] as String;
  }
}
```

---

### 6.5. `AttendanceService` & QR Check-in

```dart
import '../../core/api/api_client.dart';

class AttendanceService {
  final ApiClient apiClient;

  AttendanceService({required this.apiClient});

  // Тренер сканирует QR клиента (qr_code_value из бронирования)
  Future<Map<String, dynamic>> checkInClient({required String qrValue}) async {
    final response = await apiClient.dio.post('/trainer/checkin', data: {
      'qr_value': qrValue,
    });
    return response.data as Map<String, dynamic>;
  }

  // Клиент сканирует постоянный QR тренера
  Future<Map<String, dynamic>> scanTrainerQr({required String qrToken}) async {
    final response = await apiClient.dio.post('/qr/scan', data: {
      'qr_token': qrToken,
    });
    return response.data as Map<String, dynamic>;
  }

  // История посещений для тренера
  Future<List<dynamic>> getTrainerAttendanceLogs() async {
    final response = await apiClient.dio.get('/trainer/attendance');
    return response.data['data'] as List;
  }
}
```

---

### 6.6. `ReviewService`: Отзывы

```dart
import '../../core/api/api_client.dart';

class ReviewService {
  final ApiClient apiClient;

  ReviewService({required this.apiClient});

  // Оставить отзыв на клуб или тренера
  Future<Map<String, dynamic>> submitReview({
    required String reviewableType, // 'club' | 'trainer'
    required int reviewableId,
    required int rating, // 1 - 5
    String? comment,
  }) async {
    final response = await apiClient.dio.post('/reviews', data: {
      'reviewable_type': reviewableType,
      'reviewable_id': reviewableId,
      'rating': rating,
      if (comment != null) 'comment': comment,
    });
    return response.data as Map<String, dynamic>;
  }
}
```

---

## 7. Реализация QR-модулей во Flutter

### 7.1. Генерация QR-кода

#### Экран билета клиента (QR бронирования)
```dart
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../data/models/booking_model.dart';

class ClientQrTicketScreen extends StatelessWidget {
  final BookingModel booking;

  const ClientQrTicketScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ваш QR-билет на занятие')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: QrImageView(
                  data: booking.qrCodeValue ?? '',
                  version: QrVersions.auto,
                  size: 260.0,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Покажите этот QR-код тренеру при входе',
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Статус: ${booking.status.toUpperCase()}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

---

### 7.2. Сканирование QR-кода камерой

#### Экран сканера для тренера (Фиксация чекина)
```dart
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../data/services/attendance_service.dart';

class TrainerScannerScreen extends StatefulWidget {
  final AttendanceService attendanceService;

  const TrainerScannerScreen({super.key, required this.attendanceService});

  @override
  State<TrainerScannerScreen> createState() => _TrainerScannerScreenState();
}

class _TrainerScannerScreenState extends State<TrainerScannerScreen> {
  bool _isProcessing = false;

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    setState(() => _isProcessing = true);

    try {
      final result = await widget.attendanceService.checkInClient(
        qrValue: barcode!.rawValue!,
      );

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('✅ Посещение зафиксировано!'),
          content: Text('Клиент: ${result['client']?['name'] ?? ''}'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(() => _isProcessing = false);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка чекина: Неверный QR-код или запись уже использована'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Сканер QR клиента')),
      body: MobileScanner(
        onDetect: _onDetect,
      ),
    );
  }
}
```

---

## 8. Ролевая навигация (Client vs Trainer)

После успешного вызова `AuthService.login()` проверьте поле `user.role` и направьте пользователя на соответствующий стартовый экран:

```dart
void handlePostLogin(BuildContext context, UserModel user) {
  if (user.isTrainer) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const TrainerDashboardScreen()),
    );
  } else {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ClientHomeScreen()),
    );
  }
}
```

---

## 9. Сводная таблица REST API эндпоинтов

| Метод | URL | Доступ | Описание |
|---|---|---|---|
| `POST` | `/api/v1/auth/register` | Публичный | Регистрация клиента или тренера |
| `POST` | `/api/v1/auth/login` | Публичный | Вход по email/паролю, возврат Bearer Token |
| `POST` | `/api/v1/auth/logout` | `Bearer Token` | Выход и инвалидация токена |
| `GET` | `/api/v1/auth/me` | `Bearer Token` | Данные текущего пользователя |
| `PUT` | `/api/v1/auth/me` | `Bearer Token` | Обновление профиля и антропометрии |
| `GET` | `/api/v1/clubs` | Публичный | Список клубов с фильтрами `city`, `sport_type` |
| `GET` | `/api/v1/clubs/{slug}` | Публичный | Детальная информация о клубе |
| `GET` | `/api/v1/trainers` | Публичный | Список всех тренеров |
| `GET` | `/api/v1/trainers/{id}` | Публичный | Профиль тренера |
| `GET` | `/api/v1/bookings` | `Bearer Token` | Записи текущего клиента / тренера |
| `POST` | `/api/v1/bookings` | `Bearer Token` | Создание новой брони |
| `PUT` | `/api/v1/bookings/{id}/cancel` | `Bearer Token` | Отмена брони |
| `GET` | `/api/v1/trainer/schedule` | `Trainer` | Персональное расписание тренера |
| `POST` | `/api/v1/trainer/schedule` | `Trainer` | Добавление нового слота в расписание |
| `POST` | `/api/v1/trainer/checkin` | `Trainer` | Чекин клиента по QR-коду |
| `GET` | `/api/v1/trainer/qr` | `Trainer` | Получение постоянного QR тренера |
| `POST` | `/api/v1/qr/scan` | `Client` | Получение карточки тренера по его QR |
| `POST` | `/api/v1/reviews` | `Bearer Token` | Оставить отзыв на клуб или тренера |

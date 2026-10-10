import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:training_app/shared/models/booking.dart';
import 'package:training_app/shared/models/app_user.dart';
import 'package:training_app/shared/services/booking_service.dart';
import 'package:training_app/core/constants/enums.dart';
import 'package:training_app/features/feed/models/post.dart';
import 'package:training_app/features/feed/services/moderation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Booking Model Serialization Tests', () {
    test('Booking toMap and fromMap roundtrip preserves all fields', () {
      final now = DateTime.now();
      final original = Booking(
        id: 'test_b_1',
        clientId: 'client_100',
        clientName: 'Алексей Иванов',
        clientPhotoUrl: 'https://example.com/photo.jpg',
        trainerId: 'trainer_1',
        trainerName: 'Дмитрий Волков',
        clubId: 'club_apex',
        clubName: 'Apex Fitness',
        date: DateTime(2026, 10, 15, 14, 30),
        timeSlot: '14:30 – 15:30',
        status: BookingStatus.confirmed,
        price: 3500.0,
        priceItemName: 'Персональная тренировка',
        durationMinutes: 60,
        attended: true,
        trainerComment: 'Отличная техника приседа',
        reviewStars: 5,
        reviewText: 'Супер тренер!',
        reviewSubmitted: true,
        paymentId: 'pay_999',
        isPaid: true,
        createdAt: now,
      );

      final map = original.toMap();
      final reconstructed = Booking.fromMap(map);

      expect(reconstructed.id, equals(original.id));
      expect(reconstructed.clientId, equals(original.clientId));
      expect(reconstructed.clientName, equals(original.clientName));
      expect(reconstructed.trainerId, equals(original.trainerId));
      expect(reconstructed.trainerName, equals(original.trainerName));
      expect(reconstructed.clubName, equals(original.clubName));
      expect(reconstructed.timeSlot, equals(original.timeSlot));
      expect(reconstructed.status, equals(BookingStatus.confirmed));
      expect(reconstructed.price, equals(3500.0));
      expect(reconstructed.priceItemName, equals('Персональная тренировка'));
      expect(reconstructed.attended, isTrue);
      expect(reconstructed.trainerComment, equals('Отличная техника приседа'));
      expect(reconstructed.reviewStars, equals(5));
      expect(reconstructed.reviewText, equals('Супер тренер!'));
      expect(reconstructed.reviewSubmitted, isTrue);
      expect(reconstructed.isPaid, isTrue);
    });

    test('Booking jsonEncode / jsonDecode handles Cyrillic and nested values safely', () {
      final booking = Booking(
        id: 'json_b_1',
        clientId: 'client_2',
        clientName: 'Мария Сидорова',
        trainerId: '1',
        trainerName: 'Рамиль Абуталипов',
        clubId: 'club_1',
        clubName: 'World Class',
        date: DateTime(2026, 10, 20),
        timeSlot: '18:00 – 19:00',
        status: BookingStatus.pending,
        price: 2500,
        priceItemName: 'Кроссфит вводный',
        durationMinutes: 45,
        isPaid: false,
        createdAt: DateTime.now(),
      );

      final jsonStr = jsonEncode(booking.toMap());
      final decodedMap = jsonDecode(jsonStr) as Map<String, dynamic>;
      final parsed = Booking.fromMap(decodedMap);

      expect(parsed.clientName, equals('Мария Сидорова'));
      expect(parsed.trainerName, equals('Рамиль Абуталипов'));
      expect(parsed.isPaid, isFalse);
      expect(parsed.status, equals(BookingStatus.pending));
    });
  });

  group('BookingService Local Persistence & Operations Tests', () {
    late BookingService bookingService;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      bookingService = BookingService();
    });

    test('Local bookings seed automatically when storage is empty', () async {
      final initial = await bookingService.getLocalBookings();
      expect(initial, isNotEmpty);
      expect(initial.any((b) => b.trainerName.contains('Абуталипов')), isTrue);
    });

    test('createBooking adds booking to persistent storage', () async {
      final newBooking = Booking(
        id: 'custom_booking_123',
        clientId: 'client_777',
        clientName: 'Сергей Николаев',
        trainerId: '1',
        trainerName: 'Рамиль Абуталипов',
        clubId: 'club_1',
        clubName: 'World Class Fitness',
        date: DateTime.now().add(const Duration(days: 2)),
        timeSlot: '10:00 – 11:00',
        status: BookingStatus.confirmed,
        price: 3000,
        priceItemName: 'Функциональный тренинг',
        durationMinutes: 60,
        isPaid: true,
        createdAt: DateTime.now(),
      );

      final createdId = await bookingService.createBooking(newBooking);
      expect(createdId, equals('custom_booking_123'));

      final retrieved = await bookingService.getBooking('custom_booking_123');
      expect(retrieved, isNotNull);
      expect(retrieved!.clientName, equals('Сергей Николаев'));
      expect(retrieved.price, equals(3000));
      expect(retrieved.isPaid, isTrue);
    });

    test('markAttendance updates attendance and status', () async {
      final b = Booking(
        id: 'attend_test_1',
        clientId: 'c1',
        clientName: 'Клиент Тест',
        trainerId: 't1',
        trainerName: 'Тренер Тест',
        clubId: 'club1',
        clubName: 'Клуб',
        date: DateTime.now(),
        timeSlot: '15:00 – 16:00',
        status: BookingStatus.confirmed,
        price: 2000,
        priceItemName: 'Тренировка',
        durationMinutes: 60,
        createdAt: DateTime.now(),
      );
      await bookingService.createBooking(b);

      // Trainer marks client attended
      await bookingService.markAttendance(
        bookingId: 'attend_test_1',
        attended: true,
        comment: 'Клиент справился отлично',
      );

      final updated = await bookingService.getBooking('attend_test_1');
      expect(updated!.attended, isTrue);
      expect(updated.status, equals(BookingStatus.completed));
      expect(updated.trainerComment, equals('Клиент справился отлично'));

      // Trainer marks no-show
      await bookingService.markAttendance(
        bookingId: 'attend_test_1',
        attended: false,
      );

      final noShowUpdated = await bookingService.getBooking('attend_test_1');
      expect(noShowUpdated!.attended, isFalse);
      expect(noShowUpdated.status, equals(BookingStatus.noShow));
    });

    test('addTrainerComment adds notes without altering status', () async {
      final b = Booking(
        id: 'comment_test_1',
        clientId: 'c2',
        clientName: 'Ольга',
        trainerId: 't2',
        trainerName: 'Тренер',
        clubId: 'club',
        clubName: 'Клуб',
        date: DateTime.now(),
        timeSlot: '12:00 – 13:00',
        status: BookingStatus.confirmed,
        price: 2000,
        priceItemName: 'Тренировка',
        durationMinutes: 60,
        createdAt: DateTime.now(),
      );
      await bookingService.createBooking(b);

      await bookingService.addTrainerComment(
        bookingId: 'comment_test_1',
        comment: 'Увеличить рабочий вес на 5 кг',
      );

      final updated = await bookingService.getBooking('comment_test_1');
      expect(updated!.trainerComment, equals('Увеличить рабочий вес на 5 кг'));
      expect(updated.status, equals(BookingStatus.confirmed));
    });

    test('cancelBooking sets status to cancelled', () async {
      final b = Booking(
        id: 'cancel_test_1',
        clientId: 'c3',
        clientName: 'Клиент',
        trainerId: 't3',
        trainerName: 'Тренер',
        clubId: 'club',
        clubName: 'Клуб',
        date: DateTime.now(),
        timeSlot: '12:00 – 13:00',
        status: BookingStatus.confirmed,
        price: 2000,
        priceItemName: 'Тренировка',
        durationMinutes: 60,
        createdAt: DateTime.now(),
      );
      await bookingService.createBooking(b);
      await bookingService.cancelBooking('cancel_test_1');

      final updated = await bookingService.getBooking('cancel_test_1');
      expect(updated!.status, equals(BookingStatus.cancelled));
    });

    test('watchTrainerAllBookings pulls bookings matching trainerId or alphanumeric prefix', () async {
      final list = await bookingService.watchTrainerAllBookings('1').first;
      expect(list, isNotEmpty);
      expect(list.any((b) => b.trainerName.contains('Абуталипов')), isTrue);
    });

    test('watchClientBookings pulls bookings matching clientId', () async {
      final list = await bookingService.watchClientBookings('client_smirnov').first;
      expect(list, isNotEmpty);
      expect(list.any((b) => b.clientName.contains('Смирнов')), isTrue);
    });
  });

  group('Role-Based Model Configuration Tests', () {
    test('AppUser distinguishes trainer and client roles', () {
      final trainerUser = AppUser(
        uid: '1',
        email: 'trainer@example.com',
        name: 'Рамиль',
        role: UserRole.trainer,
        createdAt: DateTime.now(),
      );

      final clientUser = AppUser(
        uid: '2',
        email: 'client@example.com',
        name: 'Иван',
        role: UserRole.client,
        createdAt: DateTime.now(),
      );

      expect(trainerUser.role, equals(UserRole.trainer));
      expect(clientUser.role, equals(UserRole.client));
      expect(trainerUser.role == UserRole.trainer, isTrue);
      expect(clientUser.role == UserRole.trainer, isFalse);
    });
  });

  group('Post Moderation & Community Feed Tests', () {
    test('FeedPost model correctly tracks pending vs approved moderation status', () {
      final pendingPost = FeedPost(
        id: 'post_p1',
        title: 'Новая тренировка',
        authorId: 'u1',
        authorName: 'Атлет',
        authorRole: 'client',
        content: 'Сегодня выполнил сложный комплекс',
        category: 'workout',
        createdAt: DateTime.now(),
        status: 'pending',
      );

      expect(pendingPost.isPending, isTrue);
      expect(pendingPost.isApproved, isFalse);
      expect(pendingPost.status, equals('pending'));

      final approvedPost = pendingPost.copyWith(status: 'approved');
      expect(approvedPost.isPending, isFalse);
      expect(approvedPost.isApproved, isTrue);

      final map = pendingPost.toMap();
      final fromMap = FeedPost.fromMap(map);
      expect(fromMap.isPending, isTrue);
      expect(fromMap.category, equals('workout'));
    });

    test('Moderation check filters profanity and prohibited content', () {
      final badPost = ModerationService.checkContent('Здесь запрещенные вещества и мат блять');
      expect(badPost.isApproved, isFalse);
      expect(badPost.rejectionReason, isNotNull);

      final goodPost = ModerationService.checkContent('Отличная тренировка на спину и пресс в зале!');
      expect(goodPost.isApproved, isTrue);
    });
  });
}

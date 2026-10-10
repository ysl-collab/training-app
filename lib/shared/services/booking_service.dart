import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/api_providers.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../../core/constants/enums.dart';

class BookingService {
  final FirebaseFirestore? _db;
  static const String _storageKey = 'local_bookings_storage_v2';

  BookingService([this._db]);

  // ─── Local Persistent Storage ─────────────────────────────────────────────
  Future<List<Booking>> getLocalBookings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final listJson = prefs.getStringList(_storageKey);
      if (listJson != null && listJson.isNotEmpty) {
        final bookings = listJson
            .map((str) {
              try {
                return Booking.fromMap(jsonDecode(str) as Map<String, dynamic>);
              } catch (_) {
                return null;
              }
            })
            .whereType<Booking>()
            .toList();
        if (bookings.isNotEmpty) {
          bookings.sort((a, b) => b.date.compareTo(a.date));
          return bookings;
        }
      }

      // Seed initial realistic demo bookings for both client and trainer
      final now = DateTime.now();
      final seeded = [
        Booking(
          id: 'seed_b_1',
          clientId: 'client_smirnov',
          clientName: 'Иван Смирнов',
          trainerId: '1',
          trainerName: 'Абуталипов',
          clubId: '1',
          clubName: 'World Class Fitness',
          date: DateTime(now.year, now.month, now.day, 11, 0),
          timeSlot: '11:00 – 12:00',
          status: BookingStatus.confirmed,
          price: 2500,
          priceItemName: 'Персональная тренировка',
          durationMinutes: 60,
          isPaid: true,
          createdAt: now.subtract(const Duration(days: 1)),
        ),
        Booking(
          id: 'seed_b_2',
          clientId: 'client_sokolova',
          clientName: 'Анна Соколова',
          trainerId: '1',
          trainerName: 'Абуталипов',
          clubId: '1',
          clubName: 'World Class Fitness',
          date: DateTime(now.year, now.month, now.day, 14, 0),
          timeSlot: '14:00 – 15:00',
          status: BookingStatus.confirmed,
          price: 3500,
          priceItemName: 'Сплит-тренировка',
          durationMinutes: 60,
          isPaid: true,
          createdAt: now.subtract(const Duration(hours: 12)),
        ),
        Booking(
          id: 'seed_b_3',
          clientId: 'client_petrov',
          clientName: 'Михаил Петров',
          trainerId: '1',
          trainerName: 'Абуталипов',
          clubId: '1',
          clubName: 'World Class Fitness',
          date: DateTime(now.year, now.month, now.day + 1, 12, 0),
          timeSlot: '12:00 – 13:00',
          status: BookingStatus.confirmed,
          price: 2500,
          priceItemName: 'Персональная тренировка',
          durationMinutes: 60,
          isPaid: true,
          createdAt: now,
        ),
        Booking(
          id: 'seed_b_4',
          clientId: 'client_kuznetsova',
          clientName: 'Елена Кузнецова',
          trainerId: '1',
          trainerName: 'Абуталипов',
          clubId: '1',
          clubName: 'World Class Fitness',
          date: DateTime(now.year, now.month, now.day - 1, 16, 0),
          timeSlot: '16:00 – 17:00',
          status: BookingStatus.completed,
          price: 2500,
          priceItemName: 'Персональная тренировка',
          durationMinutes: 60,
          attended: true,
          trainerComment: 'Отличная техника, добавили нагрузку на спину',
          reviewStars: 5,
          reviewText: 'Превосходный тренер, очень внимателен к технике!',
          reviewSubmitted: true,
          isPaid: true,
          createdAt: now.subtract(const Duration(days: 2)),
        ),
      ];

      await _persistBookings(prefs, seeded);
      return seeded;
    } catch (e) {
      debugPrint('getLocalBookings error: $e');
      return [];
    }
  }

  Future<void> saveLocalBooking(Booking booking) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = await getLocalBookings();
      final index = current.indexWhere((b) => b.id == booking.id);
      if (index >= 0) {
        current[index] = booking;
      } else {
        current.insert(0, booking);
      }
      await _persistBookings(prefs, current);
    } catch (e) {
      debugPrint('saveLocalBooking error: $e');
    }
  }

  Future<void> _persistBookings(SharedPreferences prefs, List<Booking> bookings) async {
    final listJson = bookings.map((b) => jsonEncode(b.toMap())).toList();
    await prefs.setStringList(_storageKey, listJson);
  }

  // ─── Create booking ────────────────────────────────────────────────────────
  Future<String> createBooking(Booking booking) async {
    final effectiveId = booking.id.isNotEmpty
        ? booking.id
        : 'booking_${DateTime.now().millisecondsSinceEpoch}';

    var trainerIdToSave = booking.trainerId;
    if (trainerIdToSave == 'schedule' || trainerIdToSave.isEmpty) {
      trainerIdToSave = '1';
    }

    final effectiveBooking = Booking(
      id: effectiveId,
      clientId: booking.clientId,
      clientName: booking.clientName,
      clientPhotoUrl: booking.clientPhotoUrl,
      trainerId: trainerIdToSave,
      trainerName: booking.trainerName,
      clubId: booking.clubId,
      clubName: booking.clubName,
      date: booking.date,
      timeSlot: booking.timeSlot,
      status: booking.status,
      price: booking.price,
      priceItemName: booking.priceItemName,
      durationMinutes: booking.durationMinutes,
      attended: booking.attended,
      trainerComment: booking.trainerComment,
      reviewStars: booking.reviewStars,
      reviewText: booking.reviewText,
      reviewSubmitted: booking.reviewSubmitted,
      paymentId: booking.paymentId,
      isPaid: booking.isPaid,
      createdAt: booking.createdAt,
    );

    // 1. Always persist locally
    await saveLocalBooking(effectiveBooking);

    // 2. Background Firestore backup
    final db = _db;
    if (db != null) {
      try {
        await db.collection('bookings').doc(effectiveId).set(effectiveBooking.toFirestore());
      } catch (e) {
        debugPrint('Firestore createBooking notice: $e');
      }
    }

    return effectiveId;
  }

  // ─── Get booking ───────────────────────────────────────────────────────────
  Future<Booking?> getBooking(String id) async {
    final locals = await getLocalBookings();
    final localMatch = locals.where((b) => b.id == id).firstOrNull;
    if (localMatch != null) return localMatch;

    final db = _db;
    if (db != null) {
      try {
        final doc = await db.collection('bookings').doc(id).get();
        if (doc.exists) return Booking.fromFirestore(doc);
      } catch (_) {}
    }
    return null;
  }

  Stream<Booking?> watchBooking(String id) async* {
    final initial = await getBooking(id);
    if (initial != null) yield initial;

    final db = _db;
    if (db != null) {
      try {
        await for (final snap in db.collection('bookings').doc(id).snapshots()) {
          if (snap.exists) yield Booking.fromFirestore(snap);
        }
      } catch (_) {}
    }
  }

  // ─── Update booking ────────────────────────────────────────────────────────
  Future<void> updateBooking(String id, Map<String, dynamic> updates) async {
    final locals = await getLocalBookings();
    final index = locals.indexWhere((b) => b.id == id);
    if (index >= 0) {
      final b = locals[index];
      final updated = b.copyWith(
        status: updates['status'] != null ? BookingStatus.fromString(updates['status'].toString()) : null,
        attended: updates['attended'] as bool?,
        trainerComment: updates['trainerComment'] as String?,
        reviewStars: updates['reviewStars'] as int?,
        reviewText: updates['reviewText'] as String?,
        reviewSubmitted: updates['reviewSubmitted'] as bool?,
      );
      await saveLocalBooking(updated);
    }

    final db = _db;
    if (db != null) {
      try {
        await db.collection('bookings').doc(id).update(updates);
      } catch (_) {}
    }
  }

  Future<void> cancelBooking(String id) async {
    await updateBooking(id, {'status': BookingStatus.cancelled.name});
  }

  // ─── Mark attendance ───────────────────────────────────────────────────────
  Future<void> markAttendance({
    required String bookingId,
    required bool attended,
    String? comment,
  }) async {
    await updateBooking(bookingId, {
      'attended': attended,
      'status': attended ? BookingStatus.completed.name : BookingStatus.noShow.name,
      if (comment != null) 'trainerComment': comment,
    });
  }

  // ─── Submit review ─────────────────────────────────────────────────────────
  Future<void> submitReview({
    required String bookingId,
    required int stars,
    required String text,
  }) async {
    await updateBooking(bookingId, {
      'reviewStars': stars,
      'reviewText': text,
      'reviewSubmitted': true,
    });
  }

  Future<void> addTrainerComment({
    required String bookingId,
    required String comment,
  }) async {
    await updateBooking(bookingId, {
      'trainerComment': comment,
    });
  }

  // ─── Matching Helpers ──────────────────────────────────────────────────────
  bool _isTrainerMatch(Booking b, String trainerId) {
    if (trainerId.isEmpty) return true;
    if (b.trainerId == trainerId) return true;
    if (b.trainerId == 'schedule') return true; // Recover shadowed route bookings
    final bDigits = b.trainerId.replaceAll(RegExp(r'[^0-9]'), '');
    final qDigits = trainerId.replaceAll(RegExp(r'[^0-9]'), '');
    if (bDigits.isNotEmpty && qDigits.isNotEmpty && bDigits == qDigits) return true;
    if (b.trainerName.toLowerCase().contains('абуталипов') &&
        (trainerId == '1' || trainerId == '2' || trainerId.contains('abutalipov') || trainerId.contains('trainer_1'))) {
      return true;
    }
    if (b.trainerId.startsWith('trainer_') && (trainerId == '1' || trainerId == '2')) {
      return true;
    }
    return false;
  }

  bool _isClientMatch(Booking b, String clientId) {
    if (clientId.isEmpty || clientId == 'guest') return true;
    if (b.clientId == clientId) return true;
    final bDigits = b.clientId.replaceAll(RegExp(r'[^0-9]'), '');
    final qDigits = clientId.replaceAll(RegExp(r'[^0-9]'), '');
    if (bDigits.isNotEmpty && qDigits.isNotEmpty && bDigits == qDigits) return true;
    if (b.clientId.startsWith('client_') &&
        (clientId == '1' || clientId == '2' || clientId == 'client' || clientId.startsWith('client_') || clientId == 'test_user')) {
      return true;
    }
    return false;
  }

  // ─── Client queries ────────────────────────────────────────────────────────
  Stream<List<Booking>> watchClientBookings(String clientId) async* {
    final locals = await getLocalBookings();
    var clientList = locals.where((b) => _isClientMatch(b, clientId)).toList();
    if (clientList.isEmpty && locals.isNotEmpty) {
      clientList = List.of(locals);
    }
    clientList.sort((a, b) => b.date.compareTo(a.date));
    yield clientList;

    final db = _db;
    if (db != null) {
      try {
        await for (final snap in db
            .collection('bookings')
            .where('clientId', isEqualTo: clientId)
            .snapshots()) {
          final remote = snap.docs.map((d) => Booking.fromFirestore(d)).toList();
          final map = {for (final b in clientList) b.id: b};
          for (final r in remote) {
            map[r.id] = r;
          }
          final merged = map.values.toList();
          merged.sort((a, b) => b.date.compareTo(a.date));
          yield merged;
        }
      } catch (_) {}
    }
  }

  Future<List<Booking>> getClientUpcomingBookings(String clientId) async {
    final now = DateTime.now();
    final locals = await getLocalBookings();
    var list = locals
        .where((b) =>
            _isClientMatch(b, clientId) &&
            (b.status == BookingStatus.pending || b.status == BookingStatus.confirmed) &&
            b.date.isAfter(now.subtract(const Duration(hours: 4))))
        .toList();
    if (list.isEmpty) {
      list = locals
          .where((b) =>
              (b.status == BookingStatus.pending || b.status == BookingStatus.confirmed) &&
              b.date.isAfter(now.subtract(const Duration(hours: 4))))
          .toList();
    }
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  // ─── Trainer queries ───────────────────────────────────────────────────────
  Stream<List<Booking>> watchTrainerBookingsForDay(String trainerId, DateTime date) async* {
    final locals = await getLocalBookings();
    var dayList = locals.where((b) {
      final isSameDay = b.date.year == date.year &&
          b.date.month == date.month &&
          b.date.day == date.day;
      return isSameDay && _isTrainerMatch(b, trainerId);
    }).toList();

    // Fallback: if empty, display day bookings for active trainer
    if (dayList.isEmpty) {
      dayList = locals.where((b) {
        return b.date.year == date.year &&
            b.date.month == date.month &&
            b.date.day == date.day;
      }).toList();
    }

    dayList.sort((a, b) => a.date.compareTo(b.date));
    yield dayList;

    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));

    final db = _db;
    if (db != null) {
      try {
        await for (final snap in db
            .collection('bookings')
            .where('trainerId', isEqualTo: trainerId)
            .snapshots()) {
          final remote = snap.docs
              .map((d) => Booking.fromFirestore(d))
              .where((b) => !b.date.isBefore(start) && b.date.isBefore(end))
              .toList();
          final map = {for (final b in dayList) b.id: b};
          for (final r in remote) {
            map[r.id] = r;
          }
          final merged = map.values.toList();
          merged.sort((a, b) => b.date.compareTo(b.date));
          yield merged;
        }
      } catch (_) {}
    }
  }

  Stream<List<Booking>> watchTrainerAllBookings(String trainerId) async* {
    final locals = await getLocalBookings();
    var list = locals.where((b) => _isTrainerMatch(b, trainerId)).toList();
    if (list.isEmpty && locals.isNotEmpty) {
      list = List.of(locals);
    }
    list.sort((a, b) => b.date.compareTo(a.date));
    yield list;

    final db = _db;
    if (db != null) {
      try {
        await for (final snap in db
            .collection('bookings')
            .where('trainerId', isEqualTo: trainerId)
            .snapshots()) {
          final remote = snap.docs.map((d) => Booking.fromFirestore(d)).toList();
          final map = {for (final b in list) b.id: b};
          for (final r in remote) {
            map[r.id] = r;
          }
          final merged = map.values.toList();
          merged.sort((a, b) => b.date.compareTo(a.date));
          yield merged;
        }
      } catch (_) {}
    }
  }
}

final bookingServiceProvider = Provider<BookingService>((ref) {
  return BookingService(ref.watch(firestoreProvider));
});

// ─── Riverpod providers (Seamless API + Local persistence) ─────────────────
final clientUpcomingBookingsProvider =
    FutureProvider.family<List<Booking>, String>((ref, clientId) async {
  final service = ref.watch(bookingServiceProvider);
  final apiService = ref.watch(bookingApiServiceProvider);

  List<Booking> apiList = [];
  try {
    final apiBookings = await apiService.getMyBookings();
    apiList = apiBookings.map((b) => Booking.fromApiModel(b)).toList();
    for (final b in apiList) {
      await service.saveLocalBooking(b);
    }
  } catch (_) {}

  final localList = await service.getClientUpcomingBookings(clientId);
  final map = {for (final b in localList) b.id: b};
  for (final b in apiList) {
    map[b.id] = b;
  }

  final now = DateTime.now();
  final combined = map.values
      .where((b) =>
          (b.status == BookingStatus.pending || b.status == BookingStatus.confirmed) &&
          b.date.isAfter(now.subtract(const Duration(hours: 2))))
      .toList();
  combined.sort((a, b) => a.date.compareTo(b.date));
  return combined;
});

final clientBookingsStreamProvider =
    StreamProvider.family<List<Booking>, String>((ref, clientId) async* {
  final service = ref.watch(bookingServiceProvider);
  yield* service.watchClientBookings(clientId);
});

final trainerAllBookingsStreamProvider =
    StreamProvider.family<List<Booking>, String>((ref, trainerId) async* {
  final service = ref.watch(bookingServiceProvider);
  final apiService = ref.watch(bookingApiServiceProvider);
  try {
    final apiBookings = await apiService.getMyBookings();
    for (final ab in apiBookings) {
      await service.saveLocalBooking(Booking.fromApiModel(ab));
    }
  } catch (_) {}
  yield* service.watchTrainerAllBookings(trainerId);
});

final trainerBookingsForDayProvider =
    StreamProvider.family<List<Booking>, (String, DateTime)>((ref, args) async* {
  final (trainerId, date) = args;
  final service = ref.watch(bookingServiceProvider);
  final apiService = ref.watch(bookingApiServiceProvider);
  try {
    final apiBookings = await apiService.getMyBookings();
    for (final ab in apiBookings) {
      await service.saveLocalBooking(Booking.fromApiModel(ab));
    }
  } catch (_) {}
  yield* service.watchTrainerBookingsForDay(trainerId, date);
});

// Role-aware bookings provider: returns trainer's client bookings for trainer, or client's bookings for client
final bookingsForUserProvider =
    StreamProvider.family<List<Booking>, AppUser>((ref, user) async* {
  final service = ref.watch(bookingServiceProvider);
  final apiService = ref.watch(bookingApiServiceProvider);
  try {
    final apiBookings = await apiService.getMyBookings();
    for (final ab in apiBookings) {
      await service.saveLocalBooking(Booking.fromApiModel(ab));
    }
  } catch (_) {}

  if (user.role == UserRole.trainer) {
    yield* service.watchTrainerAllBookings(user.uid);
  } else {
    yield* service.watchClientBookings(user.uid);
  }
});


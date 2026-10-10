import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/enums.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/api_providers.dart';
import '../models/app_user.dart';
import '../models/trainer.dart';
import '../../core/constants/stock_photos.dart';

// ─── Current user profile (Connected to Laravel API) ───────────────────────
final currentAppUserProvider = StreamProvider<AppUser?>((ref) async* {
  final apiUserAsync = ref.watch(currentUserNotifierProvider);
  final user = apiUserAsync.value;
  if (user == null) {
    yield null;
    return;
  }

  final healthData = user.healthData;
  double? weight;
  double? height;
  int? age;
  HealthGoal? healthGoal;
  if (healthData != null) {
    if (healthData['weight'] != null) weight = double.tryParse(healthData['weight'].toString());
    if (healthData['height'] != null) height = double.tryParse(healthData['height'].toString());
    if (healthData['age'] != null) age = int.tryParse(healthData['age'].toString());
    if (healthData['goal'] != null) healthGoal = HealthGoal.fromValue(healthData['goal'].toString());
  }
  final avatar = user.avatar;
  final fullAvatar = (avatar != null && avatar.isNotEmpty)
      ? (avatar.startsWith('http') ? avatar : 'http://185.250.44.6/storage/$avatar')
      : null;

  yield AppUser(
    uid: user.id.toString(),
    email: user.email,
    name: user.name.isNotEmpty ? user.name : (user.email.contains('@') ? user.email.split('@').first : 'Спортсмен'),
    role: UserRole.fromString(user.role),
    photoUrl: fullAvatar,
    phone: user.phone,
    weight: weight,
    height: height,
    age: age,
    healthGoal: healthGoal,
    createdAt: DateTime.now(),
  );
});

// ─── User Service ──────────────────────────────────────────────────────────
class UserService {
  final FirebaseFirestore _db;

  UserService(this._db);

  Future<void> createUser(AppUser user) async {
    await _db.collection('users').doc(user.uid).set(user.toFirestore());
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromFirestore(doc);
  }

  Future<void> updateUser(String uid, Map<String, dynamic> updates) async {
    await _db.collection('users').doc(uid).update(updates);
  }

  Future<void> updateTrainerProfile(String uid, Map<String, dynamic> updates) async {
    await _db.collection('trainers').doc(uid).update(updates);
  }

  Stream<AppUser?> watchUser(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((snap) => snap.exists ? AppUser.fromFirestore(snap) : null);
  }
}

final userServiceProvider = Provider<UserService>((ref) {
  return UserService(ref.watch(firestoreProvider));
});

// ─── Trainer Service ───────────────────────────────────────────────────────
class TrainerService {
  final FirebaseFirestore _db;

  static final Map<String, List<TimeSlot>> defaultSchedule = {
    'ПН': [
      const TimeSlot(startTime: '09:00', endTime: '10:00'),
      const TimeSlot(startTime: '11:00', endTime: '12:00'),
      const TimeSlot(startTime: '14:00', endTime: '15:00'),
      const TimeSlot(startTime: '17:00', endTime: '18:00'),
      const TimeSlot(startTime: '19:00', endTime: '20:00'),
    ],
    'СР': [
      const TimeSlot(startTime: '09:00', endTime: '10:00'),
      const TimeSlot(startTime: '11:00', endTime: '12:00'),
      const TimeSlot(startTime: '15:00', endTime: '16:00'),
      const TimeSlot(startTime: '18:00', endTime: '19:00'),
      const TimeSlot(startTime: '20:00', endTime: '21:00'),
    ],
    'ПТ': [
      const TimeSlot(startTime: '10:00', endTime: '11:00'),
      const TimeSlot(startTime: '12:00', endTime: '13:00'),
      const TimeSlot(startTime: '16:00', endTime: '17:00'),
      const TimeSlot(startTime: '18:00', endTime: '19:00'),
    ],
  };

  static final List<Trainer> fallbackTrainers = [
    Trainer(
      uid: 'trainer_volkov',
      name: 'Дмитрий Волков',
      email: 'volkov@trainbook.app',
      photoUrl: StockPhotos.trainerRichardSmith,
      city: 'Москва',
      bio: 'Мастер спорта по бодибилдингу. 10 лет опыта тренерской деятельности. Специализация: набор сухой мышечной массы, функциональный тренинг и реабилитация.',
      specializations: ['fitness', 'crossfit'],
      rating: 4.95,
      reviewCount: 124,
      clubIds: ['club_apex_moscow'],
      schedule: defaultSchedule,
      priceList: const [
        PriceItem(id: 'tp1', name: 'Персональная тренировка', price: 3500, durationMinutes: 60),
        PriceItem(id: 'tp2', name: 'Составление плана питания и тренировок', price: 5000, durationMinutes: 90),
        PriceItem(id: 'tp3', name: 'Сплит-тренировка (для двоих)', price: 4800, durationMinutes: 60),
      ],
    ),
    Trainer(
      uid: 'trainer_smirnova',
      name: 'Анна Смирнова',
      email: 'smirnova@trainbook.app',
      photoUrl: StockPhotos.trainerAnnaCrossfit,
      city: 'Москва',
      bio: 'Сертифицированный тренер по кроссфиту и функциональному многоборью. Победитель региональных соревнований по функциональному тренингу.',
      specializations: ['crossfit', 'fitness'],
      rating: 4.88,
      reviewCount: 89,
      clubIds: ['club_apex_moscow', 'club_titan_spb'],
      schedule: defaultSchedule,
      priceList: const [
        PriceItem(id: 'tp4', name: 'Персональный CrossFit WOD', price: 3200, durationMinutes: 60),
        PriceItem(id: 'tp5', name: 'HIIT тренировка на выносливость', price: 3000, durationMinutes: 60),
      ],
    ),
    Trainer(
      uid: 'trainer_sokolov',
      name: 'Максим Соколов',
      email: 'sokolov@trainbook.app',
      photoUrl: StockPhotos.trainerMaxBoxing,
      city: 'Москва',
      bio: 'Мастер спорта международного класса по боксу. Тренировки для любого уровня: от постановки базового удара до соревновательного спарринга.',
      specializations: ['boxing', 'martial_arts'],
      rating: 4.96,
      reviewCount: 112,
      clubIds: ['club_strike_moscow'],
      schedule: defaultSchedule,
      priceList: const [
        PriceItem(id: 'tp6', name: 'Индивидуальная тренировка по боксу', price: 4000, durationMinutes: 60),
        PriceItem(id: 'tp7', name: 'Работа на лапах и защита', price: 3500, durationMinutes: 60),
      ],
    ),
    Trainer(
      uid: 'trainer_morozova',
      name: 'Елена Морозова',
      email: 'morozova@trainbook.app',
      photoUrl: StockPhotos.trainerElenaYoga,
      city: 'Санкт-Петербург',
      bio: 'Инструктор хатха-йоги и пилатеса на реформерах с международным сертификатом Yoga Alliance RYT-500. Коррекция осанки, снятие зажимов и гибкость.',
      specializations: ['yoga', 'pilates'],
      rating: 4.92,
      reviewCount: 76,
      clubIds: ['club_zen_moscow', 'club_titan_spb'],
      schedule: defaultSchedule,
      priceList: const [
        PriceItem(id: 'tp8', name: 'Индивидуальный урок йоги', price: 3000, durationMinutes: 60),
        PriceItem(id: 'tp9', name: 'Сессия стретчинга и МФР', price: 2800, durationMinutes: 55),
      ],
    ),
    Trainer(
      uid: 'chris_heria',
      name: 'Chris Heria',
      email: 'chris@heria.pro',
      photoUrl: StockPhotos.trainerChrisHeria,
      city: 'Москва',
      bio: 'Профессиональный атлет калистеники и функционального тренинга. Автор всемирно известных методик тренировок с собственным весом и взрывной силы.',
      specializations: ['calisthenics', 'fitness', 'crossfit'],
      rating: 4.98,
      reviewCount: 230,
      clubIds: ['club_apex_moscow'],
      schedule: defaultSchedule,
      priceList: const [
        PriceItem(id: 'tp10', name: 'Персональная тренировка по калистенике', price: 4500, durationMinutes: 60),
        PriceItem(id: 'tp11', name: 'Постановка элементов (горизонт, флаг)', price: 6000, durationMinutes: 75),
      ],
    ),
  ];

  TrainerService(this._db);

  Future<Trainer?> getTrainer(String uid) async {
    try {
      final doc = await _db.collection('trainers').doc(uid).get();
      if (doc.exists) return Trainer.fromFirestore(doc);
    } catch (_) {}
    return fallbackTrainers.firstWhere(
      (t) => t.uid == uid,
      orElse: () => fallbackTrainers.first,
    );
  }

  Stream<Trainer?> watchTrainer(String uid) async* {
    Trainer initialFallback = fallbackTrainers.firstWhere(
      (t) => t.uid == uid,
      orElse: () => fallbackTrainers.first.copyWith(
        uid: uid,
        name: 'Тренер',
      ),
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedPriceListStr = prefs.getString('trainer_pricelist_$uid');
      if (cachedPriceListStr != null) {
        final List list = jsonDecode(cachedPriceListStr);
        final cachedPrices = list.map((e) => PriceItem.fromMap(e as Map<String, dynamic>)).toList();
        initialFallback = initialFallback.copyWith(priceList: cachedPrices);
      }
    } catch (_) {}

    yield initialFallback;

    try {
      await for (final snap in _db.collection('trainers').doc(uid).snapshots()) {
        if (snap.exists) {
          yield Trainer.fromFirestore(snap);
        }
      }
    } catch (e) {
      debugPrint('Firestore watchTrainer notice: $e');
    }
  }

  Future<void> createTrainerProfile(Trainer trainer) async {
    try {
      await _db.collection('trainers').doc(trainer.uid).set(trainer.toFirestore());
    } catch (e) {
      debugPrint('Firestore createTrainerProfile notice: $e');
    }
  }

  Future<void> updateSchedule(String uid, Map<String, dynamic> schedule) async {
    try {
      await _db.collection('trainers').doc(uid).update({'schedule': schedule});
    } catch (e) {
      debugPrint('Firestore updateSchedule notice: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('trainer_schedule_$uid', jsonEncode(schedule));
    } catch (_) {}
  }

  Future<void> updatePriceList(String uid, List<Map<String, dynamic>> priceList) async {
    try {
      await _db.collection('trainers').doc(uid).update({'priceList': priceList});
    } catch (e) {
      debugPrint('Firestore updatePriceList notice: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('trainer_pricelist_$uid', jsonEncode(priceList));
    } catch (_) {}
  }

  Future<List<Trainer>> getTrainersByCity(String city) async {
    try {
      final snap = await _db
          .collection('trainers')
          .where('city', isEqualTo: city)
          .where('isActive', isEqualTo: true)
          .get();
      if (snap.docs.isNotEmpty) {
        return snap.docs.map((d) => Trainer.fromFirestore(d)).toList();
      }
    } catch (_) {}
    return fallbackTrainers.where((t) => t.city == city).toList();
  }

  Future<List<Trainer>> getTrainersByClub(String clubId) async {
    try {
      final snap = await _db
          .collection('trainers')
          .where('clubIds', arrayContains: clubId)
          .where('isActive', isEqualTo: true)
          .get();
      if (snap.docs.isNotEmpty) {
        return snap.docs.map((d) => Trainer.fromFirestore(d)).toList();
      }
    } catch (_) {}
    return fallbackTrainers.where((t) => t.clubIds.contains(clubId)).toList();
  }

  Future<void> addReview(String trainerId, Review review) async {
    final trainerRef = _db.collection('trainers').doc(trainerId);
    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(trainerRef);
        if (!snap.exists) return;
        final data = snap.data()!;
        final currentRating = (data['rating'] as num?)?.toDouble() ?? 0.0;
        final currentCount = (data['reviewCount'] as num?)?.toInt() ?? 0;
        final newCount = currentCount + 1;
        final newRating = ((currentRating * currentCount) + review.stars) / newCount;

        tx.update(trainerRef, {
          'reviews': FieldValue.arrayUnion([review.toMap()]),
          'rating': newRating,
          'reviewCount': newCount,
        });
      });
    } catch (_) {}
  }
}

final trainerServiceProvider = Provider<TrainerService>((ref) {
  return TrainerService(ref.watch(firestoreProvider));
});

final trainerByUidProvider = StreamProvider.family<Trainer?, String>((ref, uid) {
  return ref.watch(trainerServiceProvider).watchTrainer(uid);
});

final trainersStreamProvider = StreamProvider<List<Trainer>>((ref) async* {
  final apiService = ref.watch(clubApiServiceProvider);
  try {
    final apiTrainers = await apiService.getTrainers();
    if (apiTrainers.isNotEmpty) {
      yield apiTrainers.map((t) => Trainer.fromApiModel(t)).toList();
      return;
    }
  } catch (_) {}

  yield TrainerService.fallbackTrainers;

  try {
    await for (final snap in ref.watch(firestoreProvider).collection('trainers').snapshots()) {
      final list = snap.docs.map((d) => Trainer.fromFirestore(d)).toList();
      if (list.isNotEmpty) {
        yield list;
      }
    }
  } catch (e) {
    debugPrint('Firestore trainersStreamProvider notice: $e');
  }
});

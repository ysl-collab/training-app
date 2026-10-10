import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/enums.dart';
import '../../core/providers/auth_provider.dart';
import '../models/club.dart';
import '../models/trainer.dart';
import '../models/booking.dart';

class FirestoreSeeder {
  final FirebaseFirestore _db;

  FirestoreSeeder(this._db);

  Future<void> seedDatabase({bool force = false}) async {
    // Check if clubs already exist
    final clubsSnap = await _db.collection('clubs').limit(1).get();
    if (clubsSnap.docs.isNotEmpty && !force) {
      return; // Already seeded
    }

    final batch = _db.batch();

    // ─── 1. Seed Clubs ────────────────────────────────────────────────────────
    final clubs = [
      Club(
        id: 'club_apex_moscow',
        name: 'APEX FITNESS ARENA',
        description: 'Флагманский спортивный комплекс с новейшим оборудованием Hammer Strength, 50м бассейном, зоной кроссфита и спа-комплексом.',
        city: 'Москва',
        address: 'Пресненская наб., 12 (Башня Федерация)',
        phone: '+7 (495) 123-45-67',
        coverUrl: 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?q=80&w=1200&auto=format&fit=crop',
        sport: SportType.fitness,
        rating: 4.9,
        reviewCount: 142,
        trainerIds: ['trainer_volkov', 'trainer_smirnova'],
        priceList: const [
          PriceItem(id: 'p1', name: 'Разовая персональная тренировка', price: 3500, durationMinutes: 60),
          PriceItem(id: 'p2', name: 'Блок из 8 персональных тренировок', price: 24000, durationMinutes: 60),
          PriceItem(id: 'p3', name: 'Сплит-тренировка (для двоих)', price: 4800, durationMinutes: 60),
        ],
        adminId: 'admin_demo',
        createdAt: DateTime.now(),
        isActive: true,
      ),
      Club(
        id: 'club_strike_moscow',
        name: 'IRON STRIKE BOXING',
        description: 'Профессиональный клуб единоборств и бокса с рингами олимпийского стандарта, мешками и зоной силовой подготовки.',
        city: 'Москва',
        address: 'ул. Большая Новодмитровская, 36 (Флакон)',
        phone: '+7 (495) 765-43-21',
        coverUrl: 'https://images.unsplash.com/photo-1549719386-74dfcbf7dbed?q=80&w=1200&auto=format&fit=crop',
        sport: SportType.boxing,
        rating: 4.95,
        reviewCount: 98,
        trainerIds: ['trainer_sokolov'],
        priceList: const [
          PriceItem(id: 'p4', name: 'Индивидуальная тренировка по боксу', price: 4000, durationMinutes: 60),
          PriceItem(id: 'p5', name: 'Постановка удара и техники', price: 3500, durationMinutes: 60),
        ],
        adminId: 'admin_demo',
        createdAt: DateTime.now(),
        isActive: true,
      ),
      Club(
        id: 'club_titan_spb',
        name: 'CROSSFIT TITAN SPB',
        description: 'Официальный аффилированный кроссфит-бокс в Санкт-Петербурге с сертифицированными тренерами Level 2 и открытой площадкой.',
        city: 'Санкт-Петербург',
        address: 'наб. Обводного канала, 118',
        phone: '+7 (812) 555-78-90',
        coverUrl: 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?q=80&w=1200&auto=format&fit=crop',
        sport: SportType.crossfit,
        rating: 4.88,
        reviewCount: 84,
        trainerIds: ['trainer_morozova', 'trainer_smirnova'],
        priceList: const [
          PriceItem(id: 'p6', name: 'Вводная тренировка CrossFit', price: 2500, durationMinutes: 60),
          PriceItem(id: 'p7', name: 'Индивидуальное ведение', price: 3200, durationMinutes: 60),
        ],
        adminId: 'admin_demo',
        createdAt: DateTime.now(),
        isActive: true,
      ),
      Club(
        id: 'club_zen_moscow',
        name: 'ZEN FLOW YOGA & REFORMER',
        description: 'Уютная премиальная студия йоги, стретчинга и пилатеса на реформерах. Гармония тела и разума в центре столицы.',
        city: 'Москва',
        address: 'ул. Малая Бронная, 22',
        phone: '+7 (495) 999-11-22',
        coverUrl: 'https://images.unsplash.com/photo-1545205597-3d9d02c29597?q=80&w=1200&auto=format&fit=crop',
        sport: SportType.yoga,
        rating: 4.92,
        reviewCount: 110,
        trainerIds: ['trainer_morozova'],
        priceList: const [
          PriceItem(id: 'p8', name: 'Индивидуальный урок йоги', price: 3000, durationMinutes: 60),
          PriceItem(id: 'p9', name: 'Пилатес на реформере', price: 4000, durationMinutes: 55),
        ],
        adminId: 'admin_demo',
        createdAt: DateTime.now(),
        isActive: true,
      ),
    ];

    for (final club in clubs) {
      batch.set(_db.collection('clubs').doc(club.id), club.toFirestore());
    }

    // ─── 2. Seed Trainers ─────────────────────────────────────────────────────
    final defaultSchedule = {
      'ПН': [
        const TimeSlot(startTime: '09:00', endTime: '10:00'),
        const TimeSlot(startTime: '10:00', endTime: '11:00'),
        const TimeSlot(startTime: '14:00', endTime: '15:00'),
        const TimeSlot(startTime: '18:00', endTime: '19:00'),
      ],
      'СР': [
        const TimeSlot(startTime: '09:00', endTime: '10:00'),
        const TimeSlot(startTime: '11:00', endTime: '12:00'),
        const TimeSlot(startTime: '16:00', endTime: '17:00'),
        const TimeSlot(startTime: '19:00', endTime: '20:00'),
      ],
      'ПТ': [
        const TimeSlot(startTime: '10:00', endTime: '11:00'),
        const TimeSlot(startTime: '12:00', endTime: '13:00'),
        const TimeSlot(startTime: '15:00', endTime: '16:00'),
        const TimeSlot(startTime: '18:00', endTime: '19:00'),
      ],
    };

    final trainers = [
      Trainer(
        uid: 'trainer_volkov',
        name: 'Дмитрий Волков',
        email: 'volkov@trainbook.app',
        photoUrl: 'https://images.unsplash.com/photo-1568602471122-7832951cc4c5?q=80&w=600&auto=format&fit=crop',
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
        photoUrl: 'https://images.unsplash.com/photo-1594381898411-846e7d193883?q=80&w=600&auto=format&fit=crop',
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
        photoUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?q=80&w=600&auto=format&fit=crop',
        city: 'Москва',
        bio: 'Мастер спорта международного класса по боксу. Действующий тренер чемпионов первенства России. Обучение с нуля до соревновательного уровня.',
        specializations: ['boxing'],
        rating: 5.0,
        reviewCount: 96,
        clubIds: ['club_strike_moscow'],
        schedule: defaultSchedule,
        priceList: const [
          PriceItem(id: 'tp6', name: 'Индивидуальная тренировка по боксу', price: 4000, durationMinutes: 60),
          PriceItem(id: 'tp7', name: 'Работа на лапах и спарринг-контроль', price: 4500, durationMinutes: 60),
        ],
      ),
      Trainer(
        uid: 'trainer_morozova',
        name: 'Елена Морозова',
        email: 'morozova@trainbook.app',
        photoUrl: 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?q=80&w=600&auto=format&fit=crop',
        city: 'Санкт-Петербург',
        bio: 'Сертифицированный инструктор по Хатха-йоге, стретчингу и пилатесу (Polestar Pilates). Опыт преподавания 7 лет.',
        specializations: ['yoga'],
        rating: 4.93,
        reviewCount: 112,
        clubIds: ['club_zen_moscow', 'club_titan_spb'],
        schedule: defaultSchedule,
        priceList: const [
          PriceItem(id: 'tp8', name: 'Индивидуальная йога-сессия', price: 3000, durationMinutes: 60),
          PriceItem(id: 'tp9', name: 'Глубокий стретчинг и осанка', price: 2800, durationMinutes: 60),
        ],
      ),
    ];

    for (final trainer in trainers) {
      batch.set(_db.collection('trainers').doc(trainer.uid), trainer.toFirestore());
      batch.set(
        _db.collection('users').doc(trainer.uid),
        {
          'uid': trainer.uid,
          'name': trainer.name,
          'email': trainer.email,
          'photoUrl': trainer.photoUrl,
          'role': 'trainer',
          'city': trainer.city,
          'bio': trainer.bio,
          'createdAt': Timestamp.now(),
        },
        SetOptions(merge: true),
      );
    }

    // ─── 3. Seed Sample Bookings ──────────────────────────────────────────────
    final now = DateTime.now();
    final sampleBookings = [
      Booking(
        id: 'booking_sample_1',
        clientId: 'demo_client',
        clientName: 'Александр Иванов',
        trainerId: 'trainer_volkov',
        trainerName: 'Дмитрий Волков',
        clubId: 'club_apex_moscow',
        clubName: 'APEX FITNESS ARENA',
        date: now.add(const Duration(days: 1, hours: 3)),
        timeSlot: '11:00 - 12:00',
        status: BookingStatus.confirmed,
        price: 3500,
        priceItemName: 'Персональная тренировка',
        durationMinutes: 60,
        createdAt: now,
      ),
      Booking(
        id: 'booking_sample_2',
        clientId: 'demo_client',
        clientName: 'Александр Иванов',
        trainerId: 'trainer_sokolov',
        trainerName: 'Максим Соколов',
        clubId: 'club_strike_moscow',
        clubName: 'IRON STRIKE BOXING',
        date: now.add(const Duration(days: 3, hours: 5)),
        timeSlot: '15:00 - 16:00',
        status: BookingStatus.pending,
        price: 4000,
        priceItemName: 'Индивидуальная тренировка по боксу',
        durationMinutes: 60,
        createdAt: now,
      ),
      Booking(
        id: 'booking_sample_3',
        clientId: 'demo_client',
        clientName: 'Александр Иванов',
        trainerId: 'trainer_morozova',
        trainerName: 'Елена Морозова',
        clubId: 'club_zen_moscow',
        clubName: 'ZEN FLOW YOGA & REFORMER',
        date: now.subtract(const Duration(days: 2)),
        timeSlot: '10:00 - 11:00',
        status: BookingStatus.completed,
        price: 3000,
        priceItemName: 'Индивидуальная йога-сессия',
        durationMinutes: 60,
        attended: true,
        reviewStars: 5,
        reviewText: 'Отличная тренировка, прекрасно проработали спину и осанку!',
        reviewSubmitted: true,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ];

    for (final booking in sampleBookings) {
      batch.set(_db.collection('bookings').doc(booking.id), booking.toFirestore());
    }

    // Commit all seed documents
    await batch.commit();
  }
}

final firestoreSeederProvider = Provider<FirestoreSeeder>((ref) {
  return FirestoreSeeder(ref.watch(firestoreProvider));
});

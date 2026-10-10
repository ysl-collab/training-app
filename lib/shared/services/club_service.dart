import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/api_providers.dart';
import '../../data/models/trainer_profile_model.dart';
import '../models/club.dart';
import '../models/trainer.dart' show PriceItem;
import '../../core/constants/enums.dart';

class ClubService {
  final FirebaseFirestore _db;

  ClubService(this._db);

  // ─── Create ───────────────────────────────────────────────────────────────
  Future<String> createClub(Club club) async {
    try {
      final ref = await _db.collection('clubs').add(club.toFirestore());
      return ref.id;
    } catch (e) {
      debugPrint('Firestore createClub notice: $e');
      return club.id.isNotEmpty ? club.id : 'club_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  // ─── Read ──────────────────────────────────────────────────────────────────
  Future<Club?> getClub(String id) async {
    try {
      final doc = await _db.collection('clubs').doc(id).get();
      if (!doc.exists) return null;
      return Club.fromFirestore(doc);
    } catch (e) {
      debugPrint('Firestore getClub notice: $e');
      return null;
    }
  }

  Stream<Club?> watchClub(String id) async* {
    try {
      await for (final snap in _db.collection('clubs').doc(id).snapshots()) {
        yield snap.exists ? Club.fromFirestore(snap) : null;
      }
    } catch (e) {
      debugPrint('Firestore watchClub notice: $e');
      yield null;
    }
  }

  // ─── Update ───────────────────────────────────────────────────────────────
  Future<void> updateClub(String id, Map<String, dynamic> updates) async {
    await _db.collection('clubs').doc(id).update(updates);
  }

  Future<void> deleteClub(String id) async {
    await _db.collection('clubs').doc(id).delete();
  }

  // ─── Trainers ─────────────────────────────────────────────────────────────
  Future<void> addTrainer(String clubId, String trainerId) async {
    await _db.collection('clubs').doc(clubId).update({
      'trainerIds': FieldValue.arrayUnion([trainerId]),
    });
    await _db.collection('trainers').doc(trainerId).update({
      'clubIds': FieldValue.arrayUnion([clubId]),
    });
  }

  Future<void> removeTrainer(String clubId, String trainerId) async {
    await _db.collection('clubs').doc(clubId).update({
      'trainerIds': FieldValue.arrayRemove([trainerId]),
    });
    await _db.collection('trainers').doc(trainerId).update({
      'clubIds': FieldValue.arrayRemove([clubId]),
    });
  }

  // ─── Query ────────────────────────────────────────────────────────────────
  Future<List<Club>> getClubsByAdmin(String adminId) async {
    final snap = await _db
        .collection('clubs')
        .where('adminId', isEqualTo: adminId)
        .get();
    final list = snap.docs.map((d) => Club.fromFirestore(d)).where((c) => c.isActive).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<List<Club>> getClubsByCity(String city) async {
    final snap = await _db.collection('clubs').get();
    final list = snap.docs
        .map((d) => Club.fromFirestore(d))
        .where((c) => c.isActive && (city.isEmpty || c.city.toLowerCase() == city.toLowerCase()))
        .toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Future<List<Club>> getClubsBySport(String city, SportType sport) async {
    final snap = await _db.collection('clubs').get();
    final list = snap.docs
        .map((d) => Club.fromFirestore(d))
        .where((c) =>
            c.isActive &&
            c.sport == sport &&
            (city.isEmpty || c.city.toLowerCase() == city.toLowerCase()))
        .toList();
    return list;
  }

  Stream<List<Club>> watchClubsByCity(String city) async* {
    try {
      await for (final snap in _db.collection('clubs').snapshots()) {
        final list = snap.docs
            .map((d) => Club.fromFirestore(d))
            .where((c) => c.isActive && (city.isEmpty || c.city.toLowerCase() == city.toLowerCase()))
            .toList();
        list.sort((a, b) => a.name.compareTo(b.name));
        yield list;
      }
    } catch (e) {
      debugPrint('Firestore watchClubsByCity notice: $e');
      yield [];
    }
  }

  Future<List<Club>> getAllClubs() async {
    final snap = await _db.collection('clubs').get();
    final list = snap.docs.map((d) => Club.fromFirestore(d)).where((c) => c.isActive).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // ─── Price list ───────────────────────────────────────────────────────────
  Future<void> updatePriceList(String clubId, List<PriceItem> items) async {
    await _db.collection('clubs').doc(clubId).update({
      'priceList': items.map((e) => e.toMap()).toList(),
    });
  }
}

final clubServiceProvider = Provider<ClubService>((ref) {
  return ClubService(ref.watch(firestoreProvider));
});

// ─── Riverpod providers (connected to Laravel API backend) ─────────────────
final adminClubsProvider =
    FutureProvider.family<List<Club>, String>((ref, adminId) async {
  final apiService = ref.watch(clubApiServiceProvider);
  try {
    final apiClubs = await apiService.getClubs();
    if (apiClubs.isNotEmpty) {
      return apiClubs.map((c) => Club.fromApiModel(c)).toList();
    }
  } catch (_) {}

  final myClubs = await ref.watch(clubServiceProvider).getClubsByAdmin(adminId);
  if (myClubs.isNotEmpty) return myClubs;
  return ref.watch(clubServiceProvider).getAllClubs();
});

final clubsByCityProvider =
    StreamProvider.family<List<Club>, String>((ref, city) async* {
  final apiService = ref.watch(clubApiServiceProvider);
  try {
    final apiClubs = await apiService.getClubs(
      city: (city.isEmpty || city == 'Все города' || city == 'ALL') ? null : city,
    );
    if (apiClubs.isNotEmpty) {
      final trainers = await apiService.getTrainers().catchError((_) => <TrainerProfileModel>[]);
      final list = apiClubs.map((c) {
        final clubTrainers = trainers.where((t) => t.clubId == c.id).map((t) => t.id.toString()).toList();
        return Club.fromApiModel(c, trainerIds: clubTrainers);
      }).toList();
      yield list;
      return;
    }
  } catch (_) {}

  // Fallback to Firestore if API call is empty or unavailable
  yield* ref.watch(clubServiceProvider).watchClubsByCity(city);
});

final clubProvider =
    StreamProvider.family<Club?, String>((ref, clubId) async* {
  final apiService = ref.watch(clubApiServiceProvider);
  final intId = int.tryParse(clubId);
  if (intId != null) {
    try {
      final c = await apiService.getClubById(intId);
      final trainers = await apiService.getTrainers(clubId: intId).catchError((_) => <TrainerProfileModel>[]);
      final clubTrainers = trainers.map((t) => t.id.toString()).toList();
      yield Club.fromApiModel(c, trainerIds: clubTrainers);
      return;
    } catch (_) {}
  }

  yield* ref.watch(clubServiceProvider).watchClub(clubId);
});

final clubTrainersProvider =
    FutureProvider.family<List<TrainerProfileModel>, String>((ref, clubId) async {
  final apiService = ref.watch(clubApiServiceProvider);
  final intId = int.tryParse(clubId);
  try {
    return await apiService.getTrainers(clubId: intId);
  } catch (_) {
    return <TrainerProfileModel>[];
  }
});

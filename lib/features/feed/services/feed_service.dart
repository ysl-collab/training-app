import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/post.dart';
import 'moderation_service.dart';
import '../../../shared/services/user_service.dart';
import '../../../core/constants/stock_photos.dart';
import '../../../core/providers/api_providers.dart';
import '../../../data/models/post_model.dart';

class FeedService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Ref _ref;
  final _uuid = const Uuid();
  static const String _storageKey = 'feed_posts_storage_v3';

  FeedService(this._ref);

  /// Loads all stored posts (raw, including pending and approved)
  Future<List<FeedPost>> _getAllPostsRaw() async {
    List<FeedPost> localCached = [];

    // 1. Read local storage
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getStringList(_storageKey);
      if (cached != null && cached.isNotEmpty) {
        localCached = cached
            .map((s) {
              try {
                return FeedPost.fromMap(jsonDecode(s) as Map<String, dynamic>);
              } catch (_) {
                return null;
              }
            })
            .whereType<FeedPost>()
            .toList();
      }
    } catch (e) {
      debugPrint('Feed cache load error: $e');
    }

    // 2. Fetch approved community posts from REST API (Section 6.1)
    try {
      final apiService = _ref.read(postApiServiceProvider);
      final apiPosts = await apiService.getPosts();
      if (apiPosts.isNotEmpty) {
        final apiList = apiPosts.map((p) {
          final content = p.body.isNotEmpty ? p.body : p.title;
          return FeedPost(
            id: p.id.toString(),
            title: p.title.isNotEmpty ? p.title : 'Запись',
            authorId: p.author.id.toString(),
            authorName: p.author.name,
            authorPhotoUrl: p.author.avatarUrl,
            authorRole: 'athlete',
            content: content,
            category: p.category.isNotEmpty ? p.category : 'workout',
            imageUrl: p.imageUrl,
            likesCount: p.likesCount,
            likedByUids: p.isLikedByMe ? ['current'] : [],
            createdAt: p.createdAt,
            status: p.status ?? 'approved',
          );
        }).toList();

        final Map<String, FeedPost> mergedMap = {};
        // Keep local posts (which might include pending ones created by the user)
        for (final p in localCached) {
          mergedMap[p.id] = p;
        }
        for (final p in apiList) {
          mergedMap[p.id] = p;
        }

        final result = mergedMap.values.toList();
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        await _saveLocally(result);
        return result;
      }
    } catch (e) {
      debugPrint('REST API feed load note: $e');
    }

    // 3. Fallback to Firestore
    try {
      final snap = await _firestore
          .collection('feed_posts')
          .orderBy('createdAt', descending: true)
          .limit(40)
          .get()
          .timeout(const Duration(seconds: 2));

      if (snap.docs.isNotEmpty) {
        final firestoreList = snap.docs.map((d) => FeedPost.fromMap(d.data())).toList();
        final Map<String, FeedPost> mergedMap = {};
        for (final p in localCached) {
          mergedMap[p.id] = p;
        }
        for (final p in firestoreList) {
          mergedMap[p.id] = p;
        }
        final result = mergedMap.values.toList();
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        await _saveLocally(result);
        return result;
      }
    } catch (e) {
      debugPrint('Firestore feed offline: $e');
    }

    if (localCached.isNotEmpty) {
      return localCached;
    }

    // 4. Seed default community posts
    final seedPosts = [
      FeedPost(
        id: 'post_1',
        title: 'Утренний функциональный тренинг',
        authorId: 'trainer_1',
        authorName: 'Алексей Смирнов',
        authorPhotoUrl: StockPhotos.trainerChrisHeria,
        authorRole: 'trainer',
        content: 'Друзья, открываю набор на утренние функциональные тренировки в зале Apex Arena! Работаем на выносливость, взрывную силу и рельеф. Количество мест ограничено.',
        category: 'workout',
        imageUrl: StockPhotos.crossfitRopes,
        likesCount: 14,
        likedByUids: [],
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        status: 'approved',
      ),
      FeedPost(
        id: 'post_2',
        title: 'Обновление приложения «МоиТренировки»',
        authorId: 'admin_1',
        authorName: 'Администрация «МоиТренировки»',
        authorPhotoUrl: null,
        authorRole: 'admin',
        content: 'Добро пожаловать в обновлённую версию приложения «МоиТренировки»! Теперь вам доступны мгновенное пополнение кошелька, запись в клубы и к тренерам, уникальные QR-билеты на занятия и персональный калькулятор КБЖУ.',
        category: 'motivation',
        imageUrl: StockPhotos.gymApexArena,
        likesCount: 32,
        likedByUids: [],
        createdAt: DateTime.now().subtract(const Duration(hours: 8)),
        status: 'approved',
      ),
      FeedPost(
        id: 'post_3',
        title: 'Новый личный рекорд в жиме лежа',
        authorId: 'client_1',
        authorName: 'Дмитрий Смирнов',
        authorPhotoUrl: null,
        authorRole: 'athlete',
        content: 'Взял новый личный рекорд в жиме лежа — 125 кг! Программа работает на все 100%. Спасибо за мотивацию клубу и тренерам!',
        category: 'workout',
        imageUrl: null,
        likesCount: 8,
        likedByUids: [],
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        status: 'approved',
      ),
    ];
    await _saveLocally(seedPosts);
    return seedPosts;
  }

  /// ─── Public Community Feed: ONLY APPROVED POSTS ───────────────────────────
  Future<List<FeedPost>> loadPublicPosts({
    String? category,
    String? search,
  }) async {
    final all = await _getAllPostsRaw();
    // Strict moderation filter: posts pending moderation are NEVER shown in the public feed
    var list = all.where((p) => p.isApproved).toList();

    if (category != null && category.isNotEmpty && category != 'all') {
      list = list.where((p) => p.category.toLowerCase() == category.toLowerCase()).toList();
    }

    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      list = list.where((p) {
        return p.title.toLowerCase().contains(q) ||
            p.content.toLowerCase().contains(q) ||
            p.authorName.toLowerCase().contains(q);
      }).toList();
    }

    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// ─── My Posts: All posts authored by current user (pending, approved, rejected) ─
  Future<List<FeedPost>> loadMyPosts(String authorId) async {
    final all = await _getAllPostsRaw();
    final list = all.where((p) {
      if (authorId.isEmpty || authorId == 'guest') {
        return p.authorId == authorId || p.authorId == 'current';
      }
      return p.authorId == authorId ||
          p.authorId == 'current' ||
          (p.authorRole == 'client' && authorId == '1');
    }).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// ─── Moderation Queue: Pending posts for admin review ─────────────────────
  Future<List<FeedPost>> loadPendingModerationPosts() async {
    final all = await _getAllPostsRaw();
    final list = all.where((p) => p.isPending).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// ─── Create Post: Sends to API and holds in PENDING status ────────────────
  Future<ModerationResult> createPost({
    required String title,
    required String content,
    String category = 'workout',
    String? imageUrl,
  }) async {
    // 1. Client-side profanity & safety check
    final combinedText = '${title.trim()} ${content.trim()}';
    final moderation = ModerationService.checkContent(combinedText);
    if (!moderation.isApproved) {
      return moderation;
    }

    final user = _ref.read(currentAppUserProvider).value;
    final uid = user?.uid ?? 'current';
    final name = (user?.name != null && user!.name.isNotEmpty) ? user.name : 'Атлет';
    final photo = user?.photoUrl;
    final role = user?.role.name ?? 'client';

    // 2. Submit to backend REST API (Section 6.2 of API_INTEGRATION_GUIDE.md)
    int? createdApiId;
    try {
      final apiService = _ref.read(postApiServiceProvider);
      final apiResponse = await apiService.createPost(
        title: title.trim(),
        body: content.trim(),
        category: category,
        imageUrl: imageUrl,
      );
      createdApiId = apiResponse.id;
    } catch (e) {
      debugPrint('REST API post create note: $e');
    }

    // 3. Create FeedPost in PENDING status (holding for moderation!)
    final effectiveId = createdApiId != null && createdApiId > 0
        ? createdApiId.toString()
        : 'post_${DateTime.now().millisecondsSinceEpoch}_${_uuid.v4().substring(0, 5)}';

    final pendingPost = FeedPost(
      id: effectiveId,
      title: title.trim(),
      authorId: uid,
      authorName: name,
      authorPhotoUrl: photo,
      authorRole: role,
      content: content.trim(),
      category: category,
      imageUrl: imageUrl,
      likesCount: 0,
      likedByUids: [],
      createdAt: DateTime.now(),
      status: 'pending', // ⚠️ PENDING MODERATION!
    );

    // Save locally in pending list
    final all = await _getAllPostsRaw();
    final updated = [pendingPost, ...all];
    await _saveLocally(updated);

    // Sync to Firestore in background
    _firestore
        .collection('feed_posts')
        .doc(pendingPost.id)
        .set(pendingPost.toMap())
        .timeout(const Duration(seconds: 2))
        .catchError((_) {});

    return const ModerationResult(isApproved: true);
  }

  /// ─── Admin Moderation Action: Approve Post ────────────────────────────────
  Future<void> approvePost(String postId) async {
    final all = await _getAllPostsRaw();
    final updated = all.map((p) {
      if (p.id == postId) {
        return p.copyWith(status: 'approved', rejectionReason: null);
      }
      return p;
    }).toList();
    await _saveLocally(updated);

    try {
      await _firestore.collection('feed_posts').doc(postId).update({
        'status': 'approved',
        'rejectionReason': null,
      });
    } catch (_) {}
  }

  /// ─── Admin Moderation Action: Reject Post ────────────────────────────────
  Future<void> rejectPost(String postId, {String reason = 'Не соответствует правилам сообщества'}) async {
    final all = await _getAllPostsRaw();
    final updated = all.map((p) {
      if (p.id == postId) {
        return p.copyWith(status: 'rejected', rejectionReason: reason);
      }
      return p;
    }).toList();
    await _saveLocally(updated);

    try {
      await _firestore.collection('feed_posts').doc(postId).update({
        'status': 'rejected',
        'rejectionReason': reason,
      });
    } catch (_) {}
  }

  /// ─── Like / Unlike ────────────────────────────────────────────────────────
  Future<void> toggleLike(String postId) async {
    final user = _ref.read(currentAppUserProvider).value;
    final uid = user?.uid ?? 'current';

    final all = await _getAllPostsRaw();
    final updated = all.map((p) {
      if (p.id == postId) {
        final liked = p.likedByUids.contains(uid);
        final newUids = List<String>.from(p.likedByUids);
        if (liked) {
          newUids.remove(uid);
        } else {
          newUids.add(uid);
        }
        return p.copyWith(
          likesCount: newUids.length,
          likedByUids: newUids,
        );
      }
      return p;
    }).toList();

    await _saveLocally(updated);

    final intId = int.tryParse(postId);
    if (intId != null) {
      _ref.read(postApiServiceProvider).toggleLike(intId).catchError((_) => <String, dynamic>{});
    }

    try {
      final docRef = _firestore.collection('feed_posts').doc(postId);
      _firestore.runTransaction((tx) async {
        final snap = await tx.get(docRef);
        if (snap.exists) {
          final uids = List<String>.from(snap.data()?['likedByUids'] ?? []);
          if (uids.contains(uid)) {
            uids.remove(uid);
          } else {
            uids.add(uid);
          }
          tx.update(docRef, {
            'likedByUids': uids,
            'likesCount': uids.length,
          });
        }
      }).timeout(const Duration(seconds: 2)).catchError((_) {});
    } catch (_) {}
  }

  /// ─── Delete Post ──────────────────────────────────────────────────────────
  Future<void> deletePost(String postId) async {
    final all = await _getAllPostsRaw();
    final updated = all.where((p) => p.id != postId).toList();
    await _saveLocally(updated);

    try {
      await _firestore.collection('feed_posts').doc(postId).delete();
    } catch (e) {
      debugPrint('Firestore delete post error: $e');
    }
  }

  Future<void> _saveLocally(List<FeedPost> posts) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _storageKey,
        posts.map((p) => jsonEncode(p.toMap())).toList(),
      );
    } catch (e) {
      debugPrint('Error saving feed cache: $e');
    }
  }
}

final feedServiceProvider = Provider<FeedService>((ref) {
  return FeedService(ref);
});

final publicFeedPostsProvider =
    FutureProvider.family<List<FeedPost>, (String?, String?)>((ref, params) async {
  final (category, search) = params;
  final service = ref.watch(feedServiceProvider);
  return service.loadPublicPosts(category: category, search: search);
});

final myPostsProvider = FutureProvider.family<List<FeedPost>, String>((ref, userId) async {
  final service = ref.watch(feedServiceProvider);
  return service.loadMyPosts(userId);
});

final pendingModerationPostsProvider = FutureProvider<List<FeedPost>>((ref) async {
  final service = ref.watch(feedServiceProvider);
  return service.loadPendingModerationPosts();
});

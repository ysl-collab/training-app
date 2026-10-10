import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/enums.dart';
import '../models/trainer.dart' show PriceItem;

class Club {
  final String id;
  final String name;
  final SportType sport;
  final String city;
  final String description;
  final String adminId;
  final String? logoUrl;
  final String? coverUrl;
  final String? address;
  final String? phone;
  final String? website;
  final List<String> trainerIds;
  final List<PriceItem> priceList;
  final double rating;
  final int reviewCount;
  final bool isActive;
  final DateTime createdAt;

  const Club({
    required this.id,
    required this.name,
    required this.sport,
    required this.city,
    required this.description,
    required this.adminId,
    this.logoUrl,
    this.coverUrl,
    this.address,
    this.phone,
    this.website,
    this.trainerIds = const [],
    this.priceList = const [],
    this.rating = 0.0,
    this.reviewCount = 0,
    this.isActive = true,
    required this.createdAt,
  });

  factory Club.fromApiModel(dynamic model, {List<String>? trainerIds, List<PriceItem>? priceList}) {
    final logo = model.logo as String?;
    final cover = model.coverImage as String?;
    final fullLogo = (logo != null && logo.isNotEmpty)
        ? (logo.startsWith('http') ? logo : 'http://185.250.44.6/storage/$logo')
        : null;
    final fullCover = (cover != null && cover.isNotEmpty)
        ? (cover.startsWith('http') ? cover : 'http://185.250.44.6/storage/$cover')
        : null;

    return Club(
      id: model.id.toString(),
      name: model.name,
      sport: SportType.fromValue(model.sportType),
      city: model.city,
      description: model.description ?? '',
      adminId: 'manager_${model.id}',
      logoUrl: fullLogo,
      coverUrl: fullCover,
      address: model.address,
      phone: model.phone,
      website: model.email,
      trainerIds: trainerIds ?? [],
      priceList: priceList ?? const [],
      rating: model.rating,
      reviewCount: model.reviewsCount,
      isActive: true,
      createdAt: DateTime.now(),
    );
  }

  factory Club.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Club(
      id: doc.id,
      name: data['name'] ?? '',
      sport: SportType.fromValue(data['sport'] ?? 'other'),
      city: data['city'] ?? '',
      description: data['description'] ?? '',
      adminId: data['adminId'] ?? '',
      logoUrl: data['logoUrl'],
      coverUrl: data['coverUrl'],
      address: data['address'],
      phone: data['phone'],
      website: data['website'],
      trainerIds: List<String>.from(data['trainerIds'] ?? []),
      priceList: (data['priceList'] as List<dynamic>? ?? [])
          .map((e) => PriceItem.fromMap(e as Map<String, dynamic>))
          .toList(),
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: data['reviewCount'] ?? 0,
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'sport': sport.value,
      'city': city,
      'description': description,
      'adminId': adminId,
      'logoUrl': logoUrl,
      'coverUrl': coverUrl,
      'address': address,
      'phone': phone,
      'website': website,
      'trainerIds': trainerIds,
      'priceList': priceList.map((e) => e.toMap()).toList(),
      'rating': rating,
      'reviewCount': reviewCount,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  Club copyWith({
    String? name,
    SportType? sport,
    String? city,
    String? description,
    String? logoUrl,
    String? coverUrl,
    String? address,
    String? phone,
    String? website,
    List<String>? trainerIds,
    List<PriceItem>? priceList,
    bool? isActive,
  }) {
    return Club(
      id: id,
      name: name ?? this.name,
      sport: sport ?? this.sport,
      city: city ?? this.city,
      description: description ?? this.description,
      adminId: adminId,
      logoUrl: logoUrl ?? this.logoUrl,
      coverUrl: coverUrl ?? this.coverUrl,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      website: website ?? this.website,
      trainerIds: trainerIds ?? this.trainerIds,
      priceList: priceList ?? this.priceList,
      rating: rating,
      reviewCount: reviewCount,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
    );
  }
}


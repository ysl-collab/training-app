import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/enums.dart';

class Trainer {
  final String uid;
  final String name;
  final String email;
  final String? photoUrl;
  final String? bio;
  final String? city;
  final List<String> specializations; // sport types
  final List<String> clubIds;
  final Map<String, List<TimeSlot>> schedule; // key = DayOfWeek.short
  final List<PriceItem> priceList; // trainer-specific overrides
  final double rating;
  final int reviewCount;
  final List<Review> reviews;
  final bool isActive;
  final double? weight;
  final double? height;
  final int? age;
  final HealthGoal? healthGoal;

  const Trainer({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.bio,
    this.city,
    this.specializations = const [],
    this.clubIds = const [],
    this.schedule = const {},
    this.priceList = const [],
    this.rating = 0.0,
    this.reviewCount = 0,
    this.reviews = const [],
    this.isActive = true,
    this.weight,
    this.height,
    this.age,
    this.healthGoal,
  });

  factory Trainer.fromApiModel(dynamic model) {
    final user = model.user;
    final userName = user != null && user.name.isNotEmpty ? user.name : 'Тренер';
    final userEmail = user != null && user.email.isNotEmpty ? user.email : '';
    final avatar = user?.avatar as String?;
    final fullAvatar = (avatar != null && avatar.isNotEmpty)
        ? (avatar.startsWith('http') ? avatar : 'http://185.250.44.6/storage/$avatar')
        : null;

    final List<PriceItem> prices = [];
    if (model.priceList is List) {
      for (final p in (model.priceList as List)) {
        if (p is Map) {
          prices.add(PriceItem(
            id: p['id']?.toString() ?? 'p_${prices.length}',
            name: p['title']?.toString() ?? p['name']?.toString() ?? 'Тренировка',
            durationMinutes: int.tryParse(p['duration']?.toString() ?? '60') ?? 60,
            price: double.tryParse(p['price']?.toString() ?? '0') ?? 0.0,
          ));
        }
      }
    }

    final clubIds = <String>[];
    if (model.clubId != null) {
      clubIds.add(model.clubId.toString());
    }

    List<String> specs = [];
    if (model.specializations is List && (model.specializations as List).isNotEmpty) {
      specs = (model.specializations as List).map((e) => e.toString()).toList();
    } else if (model.specialization != null) {
      specs = [model.specialization.toString()];
    }

    return Trainer(
      uid: model.id.toString(),
      name: userName,
      email: userEmail,
      photoUrl: fullAvatar,
      bio: model.bio,
      city: model.club?.city ?? 'Москва',
      specializations: specs.isNotEmpty ? specs : const ['fitness'],
      clubIds: clubIds,
      priceList: prices,
      rating: model.rating,
      reviewCount: model.reviewsCount,
      isActive: true,
    );
  }

  factory Trainer.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // Parse schedule
    final scheduleMap = <String, List<TimeSlot>>{};
    if (data['schedule'] != null) {
      (data['schedule'] as Map<String, dynamic>).forEach((day, slots) {
        scheduleMap[day] = (slots as List<dynamic>)
            .map((s) => TimeSlot.fromMap(s as Map<String, dynamic>))
            .toList();
      });
    }

    return Trainer(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      photoUrl: data['photoUrl'],
      bio: data['bio'],
      city: data['city'],
      specializations: List<String>.from(data['specializations'] ?? []),
      clubIds: List<String>.from(data['clubIds'] ?? []),
      schedule: scheduleMap,
      priceList: (data['priceList'] as List<dynamic>? ?? [])
          .map((e) => PriceItem.fromMap(e as Map<String, dynamic>))
          .toList(),
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: data['reviewCount'] ?? 0,
      reviews: (data['reviews'] as List<dynamic>? ?? [])
          .map((e) => Review.fromMap(e as Map<String, dynamic>))
          .toList(),
      isActive: data['isActive'] ?? true,
      weight: (data['weight'] as num?)?.toDouble(),
      height: (data['height'] as num?)?.toDouble(),
      age: data['age'],
      healthGoal: data['healthGoal'] != null
          ? HealthGoal.fromValue(data['healthGoal'])
          : null,
    );
  }

  Map<String, dynamic> toFirestore() {
    final scheduleMap = <String, dynamic>{};
    schedule.forEach((day, slots) {
      scheduleMap[day] = slots.map((s) => s.toMap()).toList();
    });

    return {
      'name': name,
      'email': email,
      'photoUrl': photoUrl,
      'bio': bio,
      'city': city,
      'specializations': specializations,
      'clubIds': clubIds,
      'schedule': scheduleMap,
      'priceList': priceList.map((e) => e.toMap()).toList(),
      'rating': rating,
      'reviewCount': reviewCount,
      'reviews': reviews.map((e) => e.toMap()).toList(),
      'isActive': isActive,
      'weight': weight,
      'height': height,
      'age': age,
      'healthGoal': healthGoal?.value,
    };
  }

  String? get specialization => specializations.isNotEmpty ? specializations.first : null;

  Trainer copyWith({
    String? uid,
    String? name,
    String? email,
    String? photoUrl,
    String? bio,
    String? city,
    List<String>? specializations,
    List<String>? clubIds,
    Map<String, List<TimeSlot>>? schedule,
    List<PriceItem>? priceList,
    double? rating,
    int? reviewCount,
    List<Review>? reviews,
    bool? isActive,
    double? weight,
    double? height,
    int? age,
    HealthGoal? healthGoal,
  }) {
    return Trainer(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      city: city ?? this.city,
      specializations: specializations ?? this.specializations,
      clubIds: clubIds ?? this.clubIds,
      schedule: schedule ?? this.schedule,
      priceList: priceList ?? this.priceList,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      reviews: reviews ?? this.reviews,
      isActive: isActive ?? this.isActive,
      weight: weight ?? this.weight,
      height: height ?? this.height,
      age: age ?? this.age,
      healthGoal: healthGoal ?? this.healthGoal,
    );
  }
}

class TimeSlot {
  final String startTime; // "09:00"
  final String endTime;   // "10:00"
  final bool isAvailable;

  const TimeSlot({
    required this.startTime,
    required this.endTime,
    this.isAvailable = true,
  });

  factory TimeSlot.fromMap(Map<String, dynamic> map) {
    return TimeSlot(
      startTime: map['startTime'] ?? '',
      endTime: map['endTime'] ?? '',
      isAvailable: map['isAvailable'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'startTime': startTime,
      'endTime': endTime,
      'isAvailable': isAvailable,
    };
  }

  @override
  String toString() => '$startTime – $endTime';
}

class Review {
  final String clientId;
  final String clientName;
  final String? clientPhotoUrl;
  final int stars; // 1-5
  final String text;
  final DateTime createdAt;
  final String? bookingId;

  const Review({
    required this.clientId,
    required this.clientName,
    this.clientPhotoUrl,
    required this.stars,
    required this.text,
    required this.createdAt,
    this.bookingId,
  });

  factory Review.fromMap(Map<String, dynamic> map) {
    return Review(
      clientId: map['clientId'] ?? '',
      clientName: map['clientName'] ?? '',
      clientPhotoUrl: map['clientPhotoUrl'],
      stars: map['stars'] ?? 5,
      text: map['text'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      bookingId: map['bookingId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'clientId': clientId,
      'clientName': clientName,
      'clientPhotoUrl': clientPhotoUrl,
      'stars': stars,
      'text': text,
      'createdAt': Timestamp.fromDate(createdAt),
      'bookingId': bookingId,
    };
  }
}

class PriceItem {
  final String id;
  final String name;
  final int durationMinutes;
  final double price;
  final String? description;

  const PriceItem({
    required this.id,
    required this.name,
    required this.durationMinutes,
    required this.price,
    this.description,
  });

  factory PriceItem.fromMap(Map<String, dynamic> map) {
    return PriceItem(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      durationMinutes: map['durationMinutes'] ?? 60,
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      description: map['description'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'durationMinutes': durationMinutes,
      'price': price,
      'description': description,
    };
  }
}

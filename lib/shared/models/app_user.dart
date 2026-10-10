import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/constants/enums.dart';

class AppUser {
  final String uid;
  final String email;
  final String name;
  final UserRole role;
  final String? photoUrl;
  final String? city;
  final String? phone;
  final double? weight; // kg
  final double? height; // cm
  final int? age;
  final HealthGoal? healthGoal;
  final String? bio;
  final DateTime createdAt;
  final bool isActive;

  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.photoUrl,
    this.city,
    this.phone,
    this.weight,
    this.height,
    this.age,
    this.healthGoal,
    this.bio,
    required this.createdAt,
    this.isActive = true,
  });

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};

    DateTime parsedCreatedAt;
    final rawCreatedAt = data['createdAt'];
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else if (rawCreatedAt is int) {
      parsedCreatedAt = DateTime.fromMillisecondsSinceEpoch(rawCreatedAt);
    } else {
      parsedCreatedAt = DateTime.now();
    }

    double? parseDouble(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      if (val is String) return double.tryParse(val);
      return null;
    }

    int? parseInt(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toInt();
      if (val is String) return int.tryParse(val);
      return null;
    }

    final rawName = data['name']?.toString() ?? '';
    final rawEmail = data['email']?.toString() ?? '';

    return AppUser(
      uid: doc.id,
      email: rawEmail,
      name: rawName.isNotEmpty ? rawName : (rawEmail.contains('@') ? rawEmail.split('@').first : 'Спортсмен'),
      role: UserRole.fromString(data['role']?.toString() ?? 'client'),
      photoUrl: data['photoUrl']?.toString(),
      city: data['city']?.toString(),
      phone: data['phone']?.toString(),
      weight: parseDouble(data['weight']),
      height: parseDouble(data['height']),
      age: parseInt(data['age']),
      healthGoal: data['healthGoal'] != null
          ? HealthGoal.fromValue(data['healthGoal'].toString())
          : null,
      bio: data['bio']?.toString(),
      createdAt: parsedCreatedAt,
      isActive: data['isActive'] is bool ? data['isActive'] as bool : true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'name': name,
      'role': role.name,
      'photoUrl': photoUrl,
      'city': city,
      'phone': phone,
      'weight': weight,
      'height': height,
      'age': age,
      'healthGoal': healthGoal?.value,
      'bio': bio,
      'createdAt': Timestamp.fromDate(createdAt),
      'isActive': isActive,
    };
  }

  AppUser copyWith({
    String? name,
    String? photoUrl,
    String? city,
    String? phone,
    double? weight,
    double? height,
    int? age,
    HealthGoal? healthGoal,
    String? bio,
    bool? isActive,
  }) {
    return AppUser(
      uid: uid,
      email: email,
      name: name ?? this.name,
      role: role,
      photoUrl: photoUrl ?? this.photoUrl,
      city: city ?? this.city,
      phone: phone ?? this.phone,
      weight: weight ?? this.weight,
      height: height ?? this.height,
      age: age ?? this.age,
      healthGoal: healthGoal ?? this.healthGoal,
      bio: bio ?? this.bio,
      createdAt: createdAt,
      isActive: isActive ?? this.isActive,
    );
  }
}

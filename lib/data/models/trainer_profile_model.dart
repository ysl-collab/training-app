import 'user_model.dart';
import 'club_model.dart';

class TrainerProfileModel {
  final int id;
  final int userId;
  final int? clubId;
  final String? specialization;
  final List<String> specializations;
  final String? bio;
  final int experienceYears;
  final double hourlyRate;
  final double rating;
  final int reviewsCount;
  final String? qrToken;
  final List<dynamic>? priceList;
  final UserModel? user;
  final ClubModel? club;
  final List<dynamic>? schedules;

  TrainerProfileModel({
    required this.id,
    required this.userId,
    this.clubId,
    this.specialization,
    this.specializations = const [],
    this.bio,
    this.experienceYears = 0,
    this.hourlyRate = 0.0,
    this.rating = 0.0,
    this.reviewsCount = 0,
    this.qrToken,
    this.priceList,
    this.user,
    this.club,
    this.schedules,
  });

  factory TrainerProfileModel.fromJson(Map<String, dynamic> json) {
    List<String> specs = [];
    if (json['specializations'] is List) {
      specs = (json['specializations'] as List).map((e) => e.toString()).toList();
    } else if (json['specialization'] != null) {
      specs = [json['specialization'].toString()];
    }

    return TrainerProfileModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id'].toString()) ?? 0,
      userId: json['user_id'] is int ? json['user_id'] as int : int.tryParse(json['user_id'].toString()) ?? 0,
      clubId: json['club_id'] != null ? int.tryParse(json['club_id'].toString()) : null,
      specialization: specs.isNotEmpty ? specs.first : json['specialization'] as String?,
      specializations: specs,
      bio: json['bio'] as String?,
      experienceYears: json['experience_years'] is int
          ? json['experience_years'] as int
          : int.tryParse(json['experience_years']?.toString() ?? '0') ?? 0,
      hourlyRate: json['hourly_rate'] != null
          ? double.tryParse(json['hourly_rate'].toString()) ?? 0.0
          : 0.0,
      rating: json['rating'] != null
          ? double.tryParse(json['rating'].toString()) ?? 0.0
          : 0.0,
      reviewsCount: json['reviews_count'] is int
          ? json['reviews_count'] as int
          : int.tryParse(json['reviews_count']?.toString() ?? '0') ?? 0,
      qrToken: json['qr_token'] as String?,
      priceList: json['price_list'] as List<dynamic>?,
      user: json['user'] is Map<String, dynamic> ? UserModel.fromJson(json['user']) : null,
      club: json['club'] is Map<String, dynamic> ? ClubModel.fromJson(json['club']) : null,
      schedules: json['schedules'] as List<dynamic>?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'club_id': clubId,
    'specialization': specialization,
    'specializations': specializations,
    'bio': bio,
    'experience_years': experienceYears,
    'hourly_rate': hourlyRate,
    'rating': rating,
    'reviews_count': reviewsCount,
    'qr_token': qrToken,
    'price_list': priceList,
    'user': user?.toJson(),
    'club': club?.toJson(),
  };
}

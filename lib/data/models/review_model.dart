import 'user_model.dart';

class ReviewModel {
  final int id;
  final int userId;
  final String reviewableType; // 'App\Models\Club' | 'App\Models\TrainerProfile' | 'club' | 'trainer'
  final int reviewableId;
  final int rating;
  final String? comment;
  final DateTime createdAt;
  final UserModel? user;

  ReviewModel({
    required this.id,
    required this.userId,
    required this.reviewableType,
    required this.reviewableId,
    required this.rating,
    this.comment,
    required this.createdAt,
    this.user,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    DateTime created;
    try {
      created = DateTime.parse(json['created_at'].toString());
    } catch (_) {
      created = DateTime.now();
    }

    return ReviewModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id'].toString()) ?? 0,
      userId: json['user_id'] is int ? json['user_id'] as int : int.tryParse(json['user_id'].toString()) ?? 0,
      reviewableType: json['reviewable_type'] as String? ?? 'club',
      reviewableId: json['reviewable_id'] is int ? json['reviewable_id'] as int : int.tryParse(json['reviewable_id'].toString()) ?? 0,
      rating: json['rating'] is int ? json['rating'] as int : int.tryParse(json['rating'].toString()) ?? 5,
      comment: json['comment'] as String?,
      createdAt: created,
      user: json['user'] is Map<String, dynamic> ? UserModel.fromJson(json['user']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'reviewable_type': reviewableType,
    'reviewable_id': reviewableId,
    'rating': rating,
    'comment': comment,
  };
}

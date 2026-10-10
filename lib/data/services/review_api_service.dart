import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../models/review_model.dart';

class ReviewApiService {
  final ApiClient apiClient;

  ReviewApiService({required this.apiClient});

  // Submit review for club or trainer
  Future<ReviewModel> submitReview({
    required String reviewableType, // 'club' | 'trainer'
    required int reviewableId,
    required int rating, // 1 to 5
    String? comment,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.reviews,
      data: {
        'reviewable_type': reviewableType,
        'reviewable_id': reviewableId,
        'rating': rating,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
      },
    );

    final data = response.data;
    final json = (data is Map<String, dynamic> && data['review'] != null)
        ? data['review'] as Map<String, dynamic>
        : (data is Map<String, dynamic> && data['data'] != null
            ? data['data'] as Map<String, dynamic>
            : data as Map<String, dynamic>);
    return ReviewModel.fromJson(json);
  }
}

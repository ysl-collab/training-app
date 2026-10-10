import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../models/post_model.dart';

class PostApiService {
  final ApiClient apiClient;

  PostApiService({required this.apiClient});

  // ─── 6.1 Get Community Feed Posts ──────────────────────────────────────────
  Future<List<PostModel>> getPosts({
    String? category,
    String? search,
    int? page,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.posts,
      queryParameters: {
        if (category != null && category.isNotEmpty && category != 'all') 'category': category,
        if (search != null && search.isNotEmpty) 'search': search,
        if (page != null) 'page': page,
      },
    );

    final data = response.data;
    List items = [];
    if (data is Map<String, dynamic>) {
      if (data['data'] is List) {
        items = data['data'] as List;
      } else if (data['data'] is Map<String, dynamic> && data['data']['data'] is List) {
        items = data['data']['data'] as List;
      }
    } else if (data is List) {
      items = data;
    }

    return items.map((json) => PostModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  // ─── 6.2 Publish Post (Pending Moderation) ──────────────────────────────────
  Future<PostModel> createPost({
    required String title,
    required String body,
    required String category,
    String? imageUrl,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.posts,
      data: {
        'title': title,
        'body': body,
        'category': category,
        if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
      },
    );

    final data = response.data;
    final json = (data is Map<String, dynamic> && data['post'] != null)
        ? data['post'] as Map<String, dynamic>
        : (data is Map<String, dynamic> && data['data'] != null
            ? data['data'] as Map<String, dynamic>
            : data as Map<String, dynamic>);

    return PostModel.fromJson(json);
  }

  // ─── 6.3 Like / Unlike Post ────────────────────────────────────────────────
  Future<Map<String, dynamic>> toggleLike(int postId) async {
    final response = await apiClient.post(ApiEndpoints.postLike(postId));
    return response.data as Map<String, dynamic>;
  }
}

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../models/club_model.dart';
import '../models/trainer_profile_model.dart';

class ClubApiService {
  final ApiClient apiClient;

  ClubApiService({required this.apiClient});

  // Get list of clubs with optional filtering
  Future<List<ClubModel>> getClubs({
    String? city,
    String? sportType,
    String? search,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.clubs,
      queryParameters: {
        if (city != null && city.isNotEmpty && city != 'Все города' && city != 'ALL')
          'city': city,
        if (sportType != null && sportType.isNotEmpty && sportType != 'Все' && sportType != 'all')
          'sport_type': sportType,
        if (search != null && search.isNotEmpty) 'search': search,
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

    return items.map((json) => ClubModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  // Get club by Slug
  Future<ClubModel> getClubBySlug(String slug) async {
    final response = await apiClient.get(ApiEndpoints.clubBySlug(slug));
    final data = response.data;
    final json = (data is Map<String, dynamic> && data['data'] != null)
        ? data['data'] as Map<String, dynamic>
        : data as Map<String, dynamic>;
    return ClubModel.fromJson(json);
  }

  // Get club by ID
  Future<ClubModel> getClubById(int id) async {
    final response = await apiClient.get(ApiEndpoints.clubById(id));
    final data = response.data;
    final json = (data is Map<String, dynamic> && data['data'] != null)
        ? data['data'] as Map<String, dynamic>
        : data as Map<String, dynamic>;
    return ClubModel.fromJson(json);
  }

  // Get trainers of a club or all trainers
  Future<List<TrainerProfileModel>> getTrainers({int? clubId, String? search}) async {
    final response = await apiClient.get(
      ApiEndpoints.trainers,
      queryParameters: {
        if (clubId != null) 'club_id': clubId,
        if (search != null && search.isNotEmpty) 'search': search,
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

    return items.map((json) => TrainerProfileModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  // Get single trainer
  Future<TrainerProfileModel> getTrainerById(int id) async {
    final response = await apiClient.get(ApiEndpoints.trainerById(id));
    final data = response.data;
    final json = (data is Map<String, dynamic> && data['data'] != null)
        ? data['data'] as Map<String, dynamic>
        : data as Map<String, dynamic>;
    return TrainerProfileModel.fromJson(json);
  }
}

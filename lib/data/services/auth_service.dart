import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../models/user_model.dart';

class AuthService {
  final ApiClient apiClient;

  AuthService({required this.apiClient});

  // Login
  Future<UserModel> login({
    required String email,
    required String password,
    String? deviceName,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.login,
      data: {
        'email': email,
        'password': password,
        'device': deviceName ?? 'flutter_app',
      },
    );

    final data = response.data;
    final token = data['token'] as String;
    final userJson = data['user'] as Map<String, dynamic>;

    await apiClient.storage.saveToken(token);
    final user = UserModel.fromJson(userJson, token: token);
    await apiClient.storage.saveUserId(user.id);
    await apiClient.storage.saveUserRole(user.role);

    return user;
  }

  // Register
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String role, // 'client' | 'trainer'
    String? phone,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.register,
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
        'role': role,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
    );

    final data = response.data;
    final token = data['token'] as String;
    final userJson = data['user'] as Map<String, dynamic>;

    await apiClient.storage.saveToken(token);
    final user = UserModel.fromJson(userJson, token: token);
    await apiClient.storage.saveUserId(user.id);
    await apiClient.storage.saveUserRole(user.role);

    return user;
  }

  // Current authenticated user
  Future<UserModel> getMe() async {
    final response = await apiClient.get(ApiEndpoints.me);
    final data = response.data;
    final token = await apiClient.storage.getToken();
    final user = UserModel.fromJson(data, token: token);
    await apiClient.storage.saveUserId(user.id);
    await apiClient.storage.saveUserRole(user.role);
    return user;
  }

  // Update profile
  Future<UserModel> updateProfile({
    String? name,
    String? phone,
    String? birthDate,
    String? gender,
    Map<String, dynamic>? healthData,
  }) async {
    final response = await apiClient.put(
      ApiEndpoints.me,
      data: {
        if (name != null) 'name': name,
        if (phone != null) 'phone': phone,
        if (birthDate != null) 'birth_date': birthDate,
        if (gender != null) 'gender': gender,
        if (healthData != null) 'health_data': healthData,
      },
    );

    final token = await apiClient.storage.getToken();
    return UserModel.fromJson(response.data, token: token);
  }

  // Logout
  Future<void> logout() async {
    try {
      await apiClient.post(ApiEndpoints.logout);
    } catch (_) {
      // Even if network fails, proceed to delete local session
    } finally {
      await apiClient.storage.clearAll();
    }
  }

  Future<bool> isAuthenticated() async {
    final token = await apiClient.storage.getToken();
    return token != null && token.isNotEmpty;
  }
}

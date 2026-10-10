import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/secure_storage_service.dart';
import '../api/api_client.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/club_api_service.dart';
import '../../data/services/booking_api_service.dart';
import '../../data/services/trainer_api_service.dart';
import '../../data/services/attendance_api_service.dart';
import '../../data/services/review_api_service.dart';
import '../../data/services/post_api_service.dart';
import '../../data/models/user_model.dart';
import '../../data/models/club_model.dart';
import '../../data/models/booking_model.dart';
import '../../data/models/schedule_model.dart';
import '../../data/models/attendance_log_model.dart';
import '../../data/models/available_slot_model.dart';
import '../../data/models/schedule_grid_model.dart';
import '../../data/models/trainer_break_model.dart';
import '../../data/models/post_model.dart';

// Storage Provider
final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

// API Client Provider
final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return ApiClient(storage: storage);
});

// Service Providers
final authApiServiceProvider = Provider<AuthService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AuthService(apiClient: apiClient);
});

final clubApiServiceProvider = Provider<ClubApiService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ClubApiService(apiClient: apiClient);
});

final bookingApiServiceProvider = Provider<BookingApiService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return BookingApiService(apiClient: apiClient);
});

final trainerApiServiceProvider = Provider<TrainerApiService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return TrainerApiService(apiClient: apiClient);
});

final attendanceApiServiceProvider = Provider<AttendanceApiService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AttendanceApiService(apiClient: apiClient);
});

final reviewApiServiceProvider = Provider<ReviewApiService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ReviewApiService(apiClient: apiClient);
});

final postApiServiceProvider = Provider<PostApiService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return PostApiService(apiClient: apiClient);
});

// Auth State Provider
class CurrentUserNotifier extends StateNotifier<AsyncValue<UserModel?>> {
  final AuthService authService;

  CurrentUserNotifier(this.authService) : super(const AsyncValue.loading()) {
    checkAuth();
  }

  Future<void> checkAuth() async {
    try {
      final isAuth = await authService.isAuthenticated();
      if (!isAuth) {
        state = const AsyncValue.data(null);
        return;
      }
      final user = await authService.getMe();
      state = AsyncValue.data(user);
    } catch (e, st) {
      state = const AsyncValue.data(null);
    }
  }

  Future<UserModel> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final user = await authService.login(email: email, password: password);
      state = AsyncValue.data(user);
      return user;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? phone,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await authService.register(
        name: name,
        email: email,
        password: password,
        role: role,
        phone: phone,
      );
      state = AsyncValue.data(user);
      return user;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> logout() async {
    await authService.logout();
    state = const AsyncValue.data(null);
  }

  Future<void> updateProfile({
    String? name,
    String? phone,
    String? birthDate,
    String? gender,
    Map<String, dynamic>? healthData,
  }) async {
    try {
      final updated = await authService.updateProfile(
        name: name,
        phone: phone,
        birthDate: birthDate,
        gender: gender,
        healthData: healthData,
      );
      state = AsyncValue.data(updated);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final currentUserNotifierProvider =
    StateNotifierProvider<CurrentUserNotifier, AsyncValue<UserModel?>>((ref) {
  final authService = ref.watch(authApiServiceProvider);
  return CurrentUserNotifier(authService);
});

// Data Query Providers
final clubsListProvider = FutureProvider.family<List<ClubModel>, Map<String, String?>>((ref, params) async {
  final service = ref.watch(clubApiServiceProvider);
  return service.getClubs(
    city: params['city'],
    sportType: params['sport_type'],
    search: params['search'],
  );
});

final clubDetailProvider = FutureProvider.family<ClubModel, String>((ref, slugOrId) async {
  final service = ref.watch(clubApiServiceProvider);
  final id = int.tryParse(slugOrId);
  if (id != null) {
    return service.getClubById(id);
  }
  return service.getClubBySlug(slugOrId);
});

final myBookingsProvider = FutureProvider<List<BookingModel>>((ref) async {
  final service = ref.watch(bookingApiServiceProvider);
  return service.getMyBookings();
});

final trainerScheduleProvider = FutureProvider<List<ScheduleModel>>((ref) async {
  final service = ref.watch(trainerApiServiceProvider);
  return service.getMySchedule();
});

final trainerAttendanceLogsProvider = FutureProvider<List<AttendanceLogModel>>((ref) async {
  final service = ref.watch(attendanceApiServiceProvider);
  return service.getTrainerAttendanceLogs();
});

// Available slots for booking on specific date (Section 3.1)
final availableSlotsProvider =
    FutureProvider.family<AvailableSlotsResponse, (int, String)>((ref, args) async {
  final (trainerId, date) = args;
  final service = ref.watch(trainerApiServiceProvider);
  return service.getAvailableSlots(trainerId, date);
});

// Trainer weekly deadline grid (Section 4.1)
final trainerGridProvider = FutureProvider<ScheduleGridResponse>((ref) async {
  final service = ref.watch(trainerApiServiceProvider);
  return service.getScheduleGrid();
});

// Trainer breaks (Section 5.1)
final trainerBreaksProvider = FutureProvider<List<TrainerBreakModel>>((ref) async {
  final service = ref.watch(trainerApiServiceProvider);
  return service.getTrainerBreaks();
});

// Community Feed Posts (Section 6.1)
final communityPostsProvider =
    FutureProvider.family<List<PostModel>, Map<String, String?>>((ref, params) async {
  final service = ref.watch(postApiServiceProvider);
  return service.getPosts(
    category: params['category'],
    search: params['search'],
  );
});


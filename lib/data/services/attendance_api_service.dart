import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../models/attendance_log_model.dart';
import '../models/trainer_profile_model.dart';

class AttendanceApiService {
  final ApiClient apiClient;

  AttendanceApiService({required this.apiClient});

  // Trainer scans client QR code (booking qr_code_value)
  Future<Map<String, dynamic>> checkInClient({required String qrValue}) async {
    final response = await apiClient.post(
      ApiEndpoints.trainerCheckin,
      data: {
        'qr_value': qrValue,
      },
    );
    return response.data as Map<String, dynamic>;
  }

  // Client scans trainer QR code
  Future<TrainerProfileModel> scanTrainerQr({required String qrToken}) async {
    final response = await apiClient.post(
      ApiEndpoints.scanQr,
      data: {
        'qr_token': qrToken,
      },
    );
    final data = response.data;
    final json = (data is Map<String, dynamic> && data['trainer'] != null)
        ? data['trainer'] as Map<String, dynamic>
        : (data is Map<String, dynamic> && data['data'] != null
            ? data['data'] as Map<String, dynamic>
            : data as Map<String, dynamic>);
    return TrainerProfileModel.fromJson(json);
  }

  // Attendance log for trainer
  Future<List<AttendanceLogModel>> getTrainerAttendanceLogs() async {
    final response = await apiClient.get(ApiEndpoints.trainerAttendance);
    final data = response.data;
    List items = [];
    if (data is Map<String, dynamic> && data['data'] is List) {
      items = data['data'] as List;
    } else if (data is List) {
      items = data;
    }

    return items.map((json) => AttendanceLogModel.fromJson(json as Map<String, dynamic>)).toList();
  }
}

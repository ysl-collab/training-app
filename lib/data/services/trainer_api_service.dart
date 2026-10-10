import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../models/schedule_model.dart';
import '../models/available_slot_model.dart';
import '../models/schedule_grid_model.dart';
import '../models/trainer_break_model.dart';

class TrainerApiService {
  final ApiClient apiClient;

  TrainerApiService({required this.apiClient});

  // ─── 3.1 Available Slots for Client Booking ─────────────────────────────────
  Future<AvailableSlotsResponse> getAvailableSlots(int trainerId, String date) async {
    final response = await apiClient.get(
      ApiEndpoints.trainerAvailableSlots(trainerId),
      queryParameters: {'date': date},
    );
    final data = response.data as Map<String, dynamic>;
    return AvailableSlotsResponse.fromJson(data);
  }

  // ─── 4. Weekly Deadline Grid ────────────────────────────────────────────────
  Future<ScheduleGridResponse> getScheduleGrid() async {
    final response = await apiClient.get(ApiEndpoints.trainerScheduleGrid);
    final data = response.data as Map<String, dynamic>;
    return ScheduleGridResponse.fromJson(data);
  }

  Future<void> bulkSyncGrid(List<Map<String, dynamic>> slots) async {
    await apiClient.post(
      ApiEndpoints.trainerScheduleGridBulkSync,
      data: {'slots': slots},
    );
  }

  Future<void> toggleGridSlot({
    required String dayOfWeek,
    required String startTime,
    required String endTime,
    required bool isActive,
    int deadlineHours = 2,
    double price = 2500.0,
    int maxSlots = 1,
  }) async {
    await apiClient.post(
      ApiEndpoints.trainerScheduleGridToggleSlot,
      data: {
        'day_of_week': dayOfWeek,
        'start_time': startTime,
        'end_time': endTime,
        'is_active': isActive,
        'deadline_hours': deadlineHours,
        'price': price,
        'max_slots': maxSlots,
      },
    );
  }

  Future<void> setGridDeadline({
    required int deadlineHours,
    String dayOfWeek = 'all',
  }) async {
    await apiClient.put(
      ApiEndpoints.trainerScheduleGridDeadline,
      data: {
        'deadline_hours': deadlineHours,
        'day_of_week': dayOfWeek,
      },
    );
  }

  // ─── 5. Trainer Breaks Management ──────────────────────────────────────────
  Future<List<TrainerBreakModel>> getTrainerBreaks() async {
    final response = await apiClient.get(ApiEndpoints.trainerBreaks);
    final data = response.data;
    List items = [];
    if (data is Map<String, dynamic> && data['data'] is List) {
      items = data['data'] as List;
    } else if (data is List) {
      items = data;
    }
    return items.map((json) => TrainerBreakModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<TrainerBreakModel> createTrainerBreak({
    required String title,
    required String type, // 'daily_recurring' | 'date_range' | 'weekly_recurring'
    String? startTime,
    String? endTime,
    String? dayOfWeek,
    String? startsAt,
    String? endsAt,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.trainerBreaks,
      data: {
        'title': title,
        'type': type,
        if (startTime != null) 'start_time': startTime,
        if (endTime != null) 'end_time': endTime,
        if (dayOfWeek != null) 'day_of_week': dayOfWeek,
        if (startsAt != null) 'starts_at': startsAt,
        if (endsAt != null) 'ends_at': endsAt,
      },
    );
    final data = response.data;
    final json = (data is Map<String, dynamic> && data['data'] != null)
        ? data['data'] as Map<String, dynamic>
        : data as Map<String, dynamic>;
    return TrainerBreakModel.fromJson(json);
  }

  Future<void> updateTrainerBreak(int breakId, Map<String, dynamic> updates) async {
    await apiClient.put(
      ApiEndpoints.trainerBreakById(breakId),
      data: updates,
    );
  }

  Future<void> deleteTrainerBreak(int breakId) async {
    await apiClient.delete(ApiEndpoints.trainerBreakById(breakId));
  }

  // ─── 5.1 Check-in by QR / Booking ID ───────────────────────────────────────
  Future<Map<String, dynamic>> checkinBooking({
    required int bookingId,
    required String qrPayload,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.trainerCheckin,
      data: {
        'booking_id': bookingId,
        'qr_payload': qrPayload,
      },
    );
    return response.data as Map<String, dynamic>;
  }

  // ─── Classic Trainer Schedule Slots ───────────────────────────────────────
  Future<List<ScheduleModel>> getMySchedule() async {
    final response = await apiClient.get(ApiEndpoints.trainerSchedule);
    final data = response.data;
    List items = [];
    if (data is Map<String, dynamic> && data['data'] is List) {
      items = data['data'] as List;
    } else if (data is List) {
      items = data;
    }
    return items.map((json) => ScheduleModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  Future<ScheduleModel> createScheduleSlot({
    required String title,
    required String startTime,
    required String endTime,
    String? dayOfWeek,
    String? date,
    int maxSlots = 1,
    double? price,
    int? clubId,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.trainerSchedule,
      data: {
        'title': title,
        'start_time': startTime,
        'end_time': endTime,
        if (dayOfWeek != null) 'day_of_week': dayOfWeek,
        if (date != null) 'date': date,
        'max_slots': maxSlots,
        if (price != null) 'price': price,
        if (clubId != null) 'club_id': clubId,
      },
    );

    final data = response.data;
    final json = (data is Map<String, dynamic> && data['data'] != null)
        ? data['data'] as Map<String, dynamic>
        : data as Map<String, dynamic>;
    return ScheduleModel.fromJson(json);
  }

  Future<void> deleteScheduleSlot(int slotId) async {
    await apiClient.delete(ApiEndpoints.trainerScheduleSlot(slotId));
  }

  Future<String> getMyQrToken() async {
    final response = await apiClient.get(ApiEndpoints.trainerQr);
    return response.data['qr_token'] as String? ?? '';
  }

  Future<String> refreshMyQrToken() async {
    final response = await apiClient.post(ApiEndpoints.trainerQrRefresh);
    return response.data['qr_token'] as String? ?? '';
  }
}

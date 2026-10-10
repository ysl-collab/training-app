import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../models/booking_model.dart';

class BookingApiService {
  final ApiClient apiClient;

  BookingApiService({required this.apiClient});

  // Get my bookings (for both client and trainer)
  Future<List<BookingModel>> getMyBookings({String? status}) async {
    final response = await apiClient.get(
      ApiEndpoints.bookings,
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );

    final data = response.data;
    List items = [];
    if (data is Map<String, dynamic> && data['data'] is List) {
      items = data['data'] as List;
    } else if (data is List) {
      items = data;
    }

    return items.map((json) => BookingModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  // Create booking
  Future<BookingModel> createBooking({
    required int trainerId,
    String? bookedAt,
    String? date,
    int? scheduleId,
    int? clubId,
    String? notes,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.bookings,
      data: {
        'trainer_id': trainerId,
        if (date != null) 'date': date,
        if (bookedAt != null) 'booked_at': bookedAt,
        if (scheduleId != null) 'schedule_id': scheduleId,
        if (clubId != null) 'club_id': clubId,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
    );

    final data = response.data;
    final json = (data is Map<String, dynamic> && data['data'] != null)
        ? data['data'] as Map<String, dynamic>
        : data as Map<String, dynamic>;
    return BookingModel.fromJson(json);
  }

  // Cancel booking
  Future<BookingModel> cancelBooking(int bookingId) async {
    final response = await apiClient.put(ApiEndpoints.cancelBooking(bookingId));
    final data = response.data;
    final json = data is Map<String, dynamic> && data['booking'] != null
        ? data['booking'] as Map<String, dynamic>
        : (data is Map<String, dynamic> && data['data'] != null
            ? data['data'] as Map<String, dynamic>
            : data as Map<String, dynamic>);
    return BookingModel.fromJson(json);
  }
}

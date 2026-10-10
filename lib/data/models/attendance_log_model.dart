import 'user_model.dart';
import 'booking_model.dart';

class AttendanceLogModel {
  final int id;
  final int bookingId;
  final int clientId;
  final int trainerId;
  final DateTime checkInAt;
  final String method; // 'qr_code' | 'manual'
  final UserModel? client;
  final BookingModel? booking;

  AttendanceLogModel({
    required this.id,
    required this.bookingId,
    required this.clientId,
    required this.trainerId,
    required this.checkInAt,
    required this.method,
    this.client,
    this.booking,
  });

  factory AttendanceLogModel.fromJson(Map<String, dynamic> json) {
    DateTime checkIn;
    try {
      checkIn = DateTime.parse(json['check_in_at'].toString());
    } catch (_) {
      checkIn = DateTime.now();
    }

    return AttendanceLogModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id'].toString()) ?? 0,
      bookingId: json['booking_id'] is int ? json['booking_id'] as int : int.tryParse(json['booking_id'].toString()) ?? 0,
      clientId: json['client_id'] is int ? json['client_id'] as int : int.tryParse(json['client_id'].toString()) ?? 0,
      trainerId: json['trainer_id'] is int ? json['trainer_id'] as int : int.tryParse(json['trainer_id'].toString()) ?? 0,
      checkInAt: checkIn,
      method: json['method'] as String? ?? 'qr_code',
      client: json['client'] is Map<String, dynamic> ? UserModel.fromJson(json['client']) : null,
      booking: json['booking'] is Map<String, dynamic> ? BookingModel.fromJson(json['booking']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'booking_id': bookingId,
    'client_id': clientId,
    'trainer_id': trainerId,
    'check_in_at': checkInAt.toIso8601String(),
    'method': method,
  };
}

import 'user_model.dart';
import 'club_model.dart';
import 'trainer_profile_model.dart';

class BookingModel {
  final int id;
  final int clientId;
  final int trainerId;
  final int? scheduleId;
  final int? clubId;
  final DateTime bookedAt;
  final String status; // 'pending' | 'confirmed' | 'completed' | 'cancelled'
  final String? qrCodeValue; // UUID for check-in
  final double? price;
  final String? notes;
  final DateTime? checkedInAt;
  final UserModel? client;
  final TrainerProfileModel? trainer;
  final ClubModel? club;

  BookingModel({
    required this.id,
    required this.clientId,
    required this.trainerId,
    this.scheduleId,
    this.clubId,
    required this.bookedAt,
    required this.status,
    this.qrCodeValue,
    this.price,
    this.notes,
    this.checkedInAt,
    this.client,
    this.trainer,
    this.club,
  });

  bool get isCompleted => status == 'completed';
  bool get isConfirmed => status == 'confirmed';
  bool get isPending => status == 'pending';
  bool get isCancelled => status == 'cancelled';

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    try {
      parsedDate = DateTime.parse(json['booked_at'].toString());
    } catch (_) {
      parsedDate = DateTime.now();
    }

    DateTime? checkedIn;
    if (json['checked_in_at'] != null) {
      try {
        checkedIn = DateTime.parse(json['checked_in_at'].toString());
      } catch (_) {}
    }

    return BookingModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id'].toString()) ?? 0,
      clientId: json['client_id'] is int ? json['client_id'] as int : int.tryParse(json['client_id'].toString()) ?? 0,
      trainerId: json['trainer_id'] is int ? json['trainer_id'] as int : int.tryParse(json['trainer_id'].toString()) ?? 0,
      scheduleId: json['schedule_id'] != null ? int.tryParse(json['schedule_id'].toString()) : null,
      clubId: json['club_id'] != null ? int.tryParse(json['club_id'].toString()) : null,
      bookedAt: parsedDate,
      status: json['status'] as String? ?? 'pending',
      qrCodeValue: json['qr_code_value'] as String?,
      price: json['price'] != null ? double.tryParse(json['price'].toString()) : null,
      notes: json['notes'] as String?,
      checkedInAt: checkedIn,
      client: json['client'] is Map<String, dynamic> ? UserModel.fromJson(json['client']) : null,
      trainer: json['trainer'] is Map<String, dynamic> ? TrainerProfileModel.fromJson(json['trainer']) : null,
      club: json['club'] is Map<String, dynamic> ? ClubModel.fromJson(json['club']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'client_id': clientId,
    'trainer_id': trainerId,
    'schedule_id': scheduleId,
    'club_id': clubId,
    'booked_at': bookedAt.toIso8601String(),
    'status': status,
    'qr_code_value': qrCodeValue,
    'price': price,
    'notes': notes,
    'checked_in_at': checkedInAt?.toIso8601String(),
  };
}

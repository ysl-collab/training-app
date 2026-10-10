class AvailableSlotModel {
  final int scheduleId;
  final String startTime;
  final String endTime;
  final int maxClients;
  final int bookedCount;
  final int remainingSlots;
  final bool isAvailable;
  final String? unavailableReason; // 'trainer_on_break' | 'fully_booked' | 'past_time'
  final String? breakTitle;

  AvailableSlotModel({
    required this.scheduleId,
    required this.startTime,
    required this.endTime,
    required this.maxClients,
    required this.bookedCount,
    required this.remainingSlots,
    required this.isAvailable,
    this.unavailableReason,
    this.breakTitle,
  });

  bool get isOnBreak => unavailableReason == 'trainer_on_break';
  bool get isFullyBooked => unavailableReason == 'fully_booked';

  factory AvailableSlotModel.fromJson(Map<String, dynamic> json) {
    return AvailableSlotModel(
      scheduleId: json['schedule_id'] is int
          ? json['schedule_id'] as int
          : int.tryParse(json['schedule_id']?.toString() ?? '0') ?? 0,
      startTime: json['start_time'] as String? ?? '00:00',
      endTime: json['end_time'] as String? ?? '00:00',
      maxClients: json['max_clients'] is int
          ? json['max_clients'] as int
          : int.tryParse(json['max_clients']?.toString() ?? '1') ?? 1,
      bookedCount: json['booked_count'] is int
          ? json['booked_count'] as int
          : int.tryParse(json['booked_count']?.toString() ?? '0') ?? 0,
      remainingSlots: json['remaining_slots'] is int
          ? json['remaining_slots'] as int
          : int.tryParse(json['remaining_slots']?.toString() ?? '0') ?? 0,
      isAvailable: json['is_available'] == true || json['is_available'] == 1,
      unavailableReason: json['unavailable_reason'] as String?,
      breakTitle: json['break_title'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'schedule_id': scheduleId,
        'start_time': startTime,
        'end_time': endTime,
        'max_clients': maxClients,
        'booked_count': bookedCount,
        'remaining_slots': remainingSlots,
        'is_available': isAvailable,
        'unavailable_reason': unavailableReason,
        'break_title': breakTitle,
      };
}

class AvailableSlotsResponse {
  final int trainerId;
  final String trainerName;
  final String? clubName;
  final String date;
  final String? dayOfWeek;
  final List<AvailableSlotModel> slots;

  AvailableSlotsResponse({
    required this.trainerId,
    required this.trainerName,
    this.clubName,
    required this.date,
    this.dayOfWeek,
    required this.slots,
  });

  factory AvailableSlotsResponse.fromJson(Map<String, dynamic> json) {
    final trainerMap = json['trainer'] as Map<String, dynamic>? ?? {};
    final rawSlots = json['slots'] as List? ?? [];
    final slotsList = rawSlots
        .map((e) => AvailableSlotModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return AvailableSlotsResponse(
      trainerId: trainerMap['id'] is int
          ? trainerMap['id'] as int
          : int.tryParse(trainerMap['id']?.toString() ?? '0') ?? 0,
      trainerName: trainerMap['name'] as String? ?? '',
      clubName: trainerMap['club_name'] as String?,
      date: json['date'] as String? ?? '',
      dayOfWeek: json['day_of_week'] as String?,
      slots: slotsList,
    );
  }
}

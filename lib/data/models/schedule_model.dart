class ScheduleModel {
  final int id;
  final int trainerId;
  final int? clubId;
  final String title;
  final String? dayOfWeek; // 'mon', 'tue', etc.
  final String? date; // 'YYYY-MM-DD'
  final String startTime; // '09:00'
  final String endTime; // '10:00'
  final int maxSlots;
  final int bookedSlots;
  final double? price;
  final bool isAvailable;

  ScheduleModel({
    required this.id,
    required this.trainerId,
    this.clubId,
    required this.title,
    this.dayOfWeek,
    this.date,
    required this.startTime,
    required this.endTime,
    this.maxSlots = 1,
    this.bookedSlots = 0,
    this.price,
    this.isAvailable = true,
  });

  bool get isFull => bookedSlots >= maxSlots;

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    return ScheduleModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id'].toString()) ?? 0,
      trainerId: json['trainer_id'] is int ? json['trainer_id'] as int : int.tryParse(json['trainer_id'].toString()) ?? 0,
      clubId: json['club_id'] != null ? int.tryParse(json['club_id'].toString()) : null,
      title: json['title'] as String? ?? 'Тренировка',
      dayOfWeek: json['day_of_week'] as String?,
      date: json['date'] as String?,
      startTime: json['start_time'] as String? ?? '00:00',
      endTime: json['end_time'] as String? ?? '00:00',
      maxSlots: json['max_slots'] is int ? json['max_slots'] as int : int.tryParse(json['max_slots']?.toString() ?? '1') ?? 1,
      bookedSlots: json['booked_slots'] is int ? json['booked_slots'] as int : int.tryParse(json['booked_slots']?.toString() ?? '0') ?? 0,
      price: json['price'] != null ? double.tryParse(json['price'].toString()) : null,
      isAvailable: json['is_available'] == true || json['is_available'] == 1 || json['is_available'] == null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'trainer_id': trainerId,
    'club_id': clubId,
    'title': title,
    'day_of_week': dayOfWeek,
    'date': date,
    'start_time': startTime,
    'end_time': endTime,
    'max_slots': maxSlots,
    'booked_slots': bookedSlots,
    'price': price,
    'is_available': isAvailable,
  };
}

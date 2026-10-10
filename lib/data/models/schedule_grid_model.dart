class GridTimeInterval {
  final String start;
  final String end;

  GridTimeInterval({required this.start, required this.end});

  factory GridTimeInterval.fromJson(Map<String, dynamic> json) {
    return GridTimeInterval(
      start: json['start'] as String? ?? '00:00',
      end: json['end'] as String? ?? '00:00',
    );
  }

  Map<String, dynamic> toJson() => {'start': start, 'end': end};
}

class GridSlotModel {
  final int? id;
  final String dayOfWeek;
  final String startTime;
  final String endTime;
  bool isActive;
  int deadlineHours;
  double price;
  int maxSlots;
  String slotType; // 'personal' | 'group'
  String title;

  GridSlotModel({
    this.id,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.isActive,
    this.deadlineHours = 2,
    this.price = 2500.0,
    this.maxSlots = 1,
    this.slotType = 'personal',
    this.title = 'Персональная тренировка',
  });

  factory GridSlotModel.fromJson(Map<String, dynamic> json) {
    return GridSlotModel(
      id: json['id'] != null ? int.tryParse(json['id'].toString()) : null,
      dayOfWeek: json['day_of_week'] as String? ?? 'mon',
      startTime: json['start_time'] as String? ?? '00:00',
      endTime: json['end_time'] as String? ?? '00:00',
      isActive: json['is_active'] == true || json['is_active'] == 1,
      deadlineHours: json['deadline_hours'] is int
          ? json['deadline_hours'] as int
          : int.tryParse(json['deadline_hours']?.toString() ?? '2') ?? 2,
      price: json['price'] != null
          ? double.tryParse(json['price'].toString()) ?? 2500.0
          : 2500.0,
      maxSlots: json['max_slots'] is int
          ? json['max_slots'] as int
          : int.tryParse(json['max_slots']?.toString() ?? '1') ?? 1,
      slotType: json['slot_type'] as String? ?? 'personal',
      title: json['title'] as String? ?? 'Персональная тренировка',
    );
  }

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'day_of_week': dayOfWeek,
        'start_time': startTime,
        'end_time': endTime,
        'is_active': isActive,
        'deadline_hours': deadlineHours,
        'price': price,
        'max_slots': maxSlots,
        'slot_type': slotType,
        'title': title,
      };
}

class GridDayModel {
  final String dayKey;
  final String dayName;
  final int activeSlotsCount;
  final List<GridSlotModel> slots;

  GridDayModel({
    required this.dayKey,
    required this.dayName,
    required this.activeSlotsCount,
    required this.slots,
  });

  factory GridDayModel.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'] as List? ?? [];
    return GridDayModel(
      dayKey: json['day_key'] as String? ?? '',
      dayName: json['day_name'] as String? ?? '',
      activeSlotsCount: json['active_slots_count'] is int
          ? json['active_slots_count'] as int
          : int.tryParse(json['active_slots_count']?.toString() ?? '0') ?? 0,
      slots: rawSlots
          .map((e) => GridSlotModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class GridStatsModel {
  final int totalActiveSlots;
  final int defaultDeadlineHours;

  GridStatsModel({
    required this.totalActiveSlots,
    required this.defaultDeadlineHours,
  });

  factory GridStatsModel.fromJson(Map<String, dynamic> json) {
    return GridStatsModel(
      totalActiveSlots: json['total_active_slots'] is int
          ? json['total_active_slots'] as int
          : int.tryParse(json['total_active_slots']?.toString() ?? '0') ?? 0,
      defaultDeadlineHours: json['default_deadline_hours'] is int
          ? json['default_deadline_hours'] as int
          : int.tryParse(json['default_deadline_hours']?.toString() ?? '2') ?? 2,
    );
  }
}

class ScheduleGridResponse {
  final int trainerId;
  final String trainerName;
  final double defaultPrice;
  final List<GridTimeInterval> timeIntervals;
  final List<GridDayModel> days;
  final GridStatsModel stats;

  ScheduleGridResponse({
    required this.trainerId,
    required this.trainerName,
    required this.defaultPrice,
    required this.timeIntervals,
    required this.days,
    required this.stats,
  });

  factory ScheduleGridResponse.fromJson(Map<String, dynamic> json) {
    final trainerMap = json['trainer'] as Map<String, dynamic>? ?? {};
    final rawIntervals = json['time_intervals'] as List? ?? [];
    final rawDays = json['days'] as List? ?? [];
    final statsMap = json['stats'] as Map<String, dynamic>? ?? {};

    return ScheduleGridResponse(
      trainerId: trainerMap['id'] is int
          ? trainerMap['id'] as int
          : int.tryParse(trainerMap['id']?.toString() ?? '0') ?? 0,
      trainerName: trainerMap['name'] as String? ?? '',
      defaultPrice: trainerMap['default_price'] != null
          ? double.tryParse(trainerMap['default_price'].toString()) ?? 2500.0
          : 2500.0,
      timeIntervals: rawIntervals
          .map((e) => GridTimeInterval.fromJson(e as Map<String, dynamic>))
          .toList(),
      days: rawDays
          .map((e) => GridDayModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      stats: GridStatsModel.fromJson(statsMap),
    );
  }
}

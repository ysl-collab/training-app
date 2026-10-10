class TrainerBreakModel {
  final int id;
  final String title;
  final String type; // 'daily_recurring' | 'date_range' | 'weekly_recurring'
  final String? startTime;
  final String? endTime;
  final String? dayOfWeek;
  final DateTime? startsAt;
  final DateTime? endsAt;

  TrainerBreakModel({
    required this.id,
    required this.title,
    required this.type,
    this.startTime,
    this.endTime,
    this.dayOfWeek,
    this.startsAt,
    this.endsAt,
  });

  bool get isDaily => type == 'daily_recurring';
  bool get isDateRange => type == 'date_range';
  bool get isWeekly => type == 'weekly_recurring';

  factory TrainerBreakModel.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic val) {
      if (val == null) return null;
      try {
        return DateTime.parse(val.toString());
      } catch (_) {
        return null;
      }
    }

    return TrainerBreakModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title'] as String? ?? 'Перерыв',
      type: json['type'] as String? ?? 'daily_recurring',
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      dayOfWeek: json['day_of_week'] as String?,
      startsAt: parseDate(json['starts_at']),
      endsAt: parseDate(json['ends_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type,
        if (startTime != null) 'start_time': startTime,
        if (endTime != null) 'end_time': endTime,
        if (dayOfWeek != null) 'day_of_week': dayOfWeek,
        if (startsAt != null) 'starts_at': startsAt?.toIso8601String(),
        if (endsAt != null) 'ends_at': endsAt?.toIso8601String(),
      };
}

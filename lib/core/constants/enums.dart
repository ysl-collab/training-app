// Sport types for clubs
enum SportType {
  football('football', 'Футбол', '⚽'),
  basketball('basketball', 'Баскетбол', '🏀'),
  volleyball('volleyball', 'Волейбол', '🏐'),
  boxing('boxing', 'Бокс', '🥊'),
  mma('mma', 'MMA', '🥋'),
  swimming('swimming', 'Плавание', '🏊'),
  tennis('tennis', 'Теннис', '🎾'),
  fitness('fitness', 'Фитнес', '💪'),
  yoga('yoga', 'Йога', '🧘'),
  crossfit('crossfit', 'CrossFit', '🏋️'),
  cycling('cycling', 'Велоспорт', '🚴'),
  running('running', 'Бег', '🏃'),
  martial_arts('martial_arts', 'Единоборства', '🥋'),
  gymnastics('gymnastics', 'Гимнастика', '🤸'),
  hockey('hockey', 'Хоккей', '🏒'),
  other('other', 'Другое', '🏅');

  final String value;
  final String label;
  final String emoji;

  const SportType(this.value, this.label, this.emoji);

  static SportType fromValue(String value) {
    return SportType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => SportType.other,
    );
  }
}

// User roles
enum UserRole {
  admin,
  trainer,
  client;

  String get label {
    switch (this) {
      case UserRole.admin:
        return 'Администратор';
      case UserRole.trainer:
        return 'Тренер';
      case UserRole.client:
        return 'Клиент';
    }
  }

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (e) => e.name == value,
      orElse: () => UserRole.client,
    );
  }
}

// Booking status
enum BookingStatus {
  pending,
  confirmed,
  completed,
  cancelled,
  noShow;

  String get label {
    switch (this) {
      case BookingStatus.pending:
        return 'Ожидает';
      case BookingStatus.confirmed:
        return 'Подтверждено';
      case BookingStatus.completed:
        return 'Завершено';
      case BookingStatus.cancelled:
        return 'Отменено';
      case BookingStatus.noShow:
        return 'Не явился';
    }
  }

  static BookingStatus fromString(String value) {
    return BookingStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BookingStatus.pending,
    );
  }
}

// КБЖУ goals
enum HealthGoal {
  lose_weight('lose_weight', 'Похудение', -500),
  maintain('maintain', 'Поддержание', 0),
  gain_muscle('gain_muscle', 'Набор массы', 500),
  athlete('athlete', 'Спортивная форма', 300);

  final String value;
  final String label;
  final int calorieAdjustment;

  const HealthGoal(this.value, this.label, this.calorieAdjustment);

  static HealthGoal fromValue(String value) {
    return HealthGoal.values.firstWhere(
      (e) => e.value == value,
      orElse: () => HealthGoal.maintain,
    );
  }
}

// Days of week
enum DayOfWeek {
  monday('mon', 'Пн'),
  tuesday('tue', 'Вт'),
  wednesday('wed', 'Ср'),
  thursday('thu', 'Чт'),
  friday('fri', 'Пт'),
  saturday('sat', 'Сб'),
  sunday('sun', 'Вс');

  final String short;
  final String label;

  const DayOfWeek(this.short, this.label);
}

/// КБЖУ Calculator
/// Mifflin-St Jeor Equation for BMR
/// Then multiplied by activity factor
class KbjuCalculator {
  static KbjuResult calculate({
    required double weight, // kg
    required double height, // cm
    required int age,
    required bool isMale,
    required ActivityLevel activity,
    required HealthGoal goal,
  }) {
    // BMR (Mifflin-St Jeor)
    double bmr;
    if (isMale) {
      bmr = 10 * weight + 6.25 * height - 5 * age + 5;
    } else {
      bmr = 10 * weight + 6.25 * height - 5 * age - 161;
    }

    // TDEE
    final double tdee = bmr * activity.factor;

    // Goal adjustment
    final double calories = (tdee + goal.calorieAdjustment).clamp(1200, 4000);

    // Macros (protein, fat, carbs in grams)
    double protein;
    double fat;
    double carbs;

    switch (goal) {
      case HealthGoal.lose_weight:
        protein = weight * 2.0; // high protein for muscle preservation
        fat = weight * 0.9;
        carbs = (calories - protein * 4 - fat * 9) / 4;
        break;
      case HealthGoal.gain_muscle:
        protein = weight * 2.2;
        fat = weight * 1.0;
        carbs = (calories - protein * 4 - fat * 9) / 4;
        break;
      case HealthGoal.athlete:
        protein = weight * 2.4;
        fat = weight * 1.2;
        carbs = (calories - protein * 4 - fat * 9) / 4;
        break;
      case HealthGoal.maintain:
      default:
        protein = weight * 1.6;
        fat = weight * 1.0;
        carbs = (calories - protein * 4 - fat * 9) / 4;
        break;
    }

    return KbjuResult(
      calories: calories.round(),
      protein: protein.clamp(50, 300).round(),
      fat: fat.clamp(30, 200).round(),
      carbs: carbs.clamp(50, 500).round(),
      bmr: bmr.round(),
      tdee: tdee.round(),
    );
  }
}

class KbjuResult {
  final int calories;
  final int protein;
  final int fat;
  final int carbs;
  final int bmr;
  final int tdee;

  const KbjuResult({
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.bmr,
    required this.tdee,
  });
}

enum ActivityLevel {
  sedentary(1.2, 'Сидячий образ жизни', 'Мало или нет физических нагрузок'),
  light(1.375, 'Лёгкая активность', '1-3 тренировки в неделю'),
  moderate(1.55, 'Умеренная активность', '3-5 тренировок в неделю'),
  active(1.725, 'Высокая активность', '6-7 тренировок в неделю'),
  very_active(1.9, 'Очень высокая активность', 'Профессиональный спорт + физический труд');

  final double factor;
  final String label;
  final String description;

  const ActivityLevel(this.factor, this.label, this.description);
}

enum HealthGoal {
  lose_weight(-500, 'Похудение', '−500 ккал от нормы', '🔥'),
  maintain(0, 'Поддержание', 'Норма', '⚖️'),
  gain_muscle(300, 'Набор мышц', '+300 ккал к норме', '💪'),
  athlete(500, 'Набор массы', '+500 ккал к норме', '🏋️');

  final int calorieAdjustment;
  final String label;
  final String description;
  final String emoji;

  const HealthGoal(this.calorieAdjustment, this.label, this.description, this.emoji);
}

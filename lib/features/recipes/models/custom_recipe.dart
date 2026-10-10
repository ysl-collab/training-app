import 'package:training_app/features/health/services/kbju_calculator.dart';

class CustomRecipe {
  final String id;
  final String name;
  final String authorId;
  final HealthGoal goal;
  final int calories;
  final int protein;
  final int fat;
  final int carbs;
  final String emoji;
  final List<String> ingredients;
  final List<String> steps;
  final DateTime createdAt;

  const CustomRecipe({
    required this.id,
    required this.name,
    required this.authorId,
    required this.goal,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.emoji,
    required this.ingredients,
    required this.steps,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'authorId': authorId,
        'goal': goal.name,
        'calories': calories,
        'protein': protein,
        'fat': fat,
        'carbs': carbs,
        'emoji': emoji,
        'ingredients': ingredients,
        'steps': steps,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CustomRecipe.fromMap(Map<String, dynamic> map) => CustomRecipe(
        id: map['id'] ?? '',
        name: map['name'] ?? '',
        authorId: map['authorId'] ?? '',
        goal: HealthGoal.values.firstWhere(
          (g) => g.name == map['goal'],
          orElse: () => HealthGoal.maintain,
        ),
        calories: (map['calories'] as num?)?.toInt() ?? 0,
        protein: (map['protein'] as num?)?.toInt() ?? 0,
        fat: (map['fat'] as num?)?.toInt() ?? 0,
        carbs: (map['carbs'] as num?)?.toInt() ?? 0,
        emoji: map['emoji'] ?? '🥗',
        ingredients: List<String>.from(map['ingredients'] ?? []),
        steps: List<String>.from(map['steps'] ?? []),
        createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
      );
}

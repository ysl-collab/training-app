import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:training_app/core/theme/app_theme.dart';
import 'package:training_app/features/health/services/kbju_calculator.dart';
import 'package:training_app/features/recipes/models/custom_recipe.dart';
import 'package:training_app/features/recipes/services/recipe_service.dart';
import 'package:training_app/shared/widgets/brutalist_button.dart';
import 'package:training_app/shared/widgets/brutalist_snackbar.dart';

class CreateRecipeScreen extends ConsumerStatefulWidget {
  const CreateRecipeScreen({super.key});

  @override
  ConsumerState<CreateRecipeScreen> createState() => _CreateRecipeScreenState();
}

class _CreateRecipeScreenState extends ConsumerState<CreateRecipeScreen> {
  final _nameCtrl = TextEditingController();
  final _caloriesCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();

  HealthGoal _goal = HealthGoal.maintain;
  String _selectedEmoji = '🥗';

  final List<TextEditingController> _ingredientCtrls = [
    TextEditingController(text: 'Куриное филе (150 г)'),
    TextEditingController(text: 'Свежие овощи (100 г)'),
  ];

  final List<TextEditingController> _stepCtrls = [
    TextEditingController(text: 'Подготовить и нарезать ингредиенты'),
    TextEditingController(text: 'Обжарить или запечь до готовности'),
  ];

  bool _isSaving = false;

  final _emojis = ['🥗', '🍗', '🥩', '🥞', '🥪', '🍲', '🥑', '🥚', '🐟', '🥣'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _caloriesCtrl.dispose();
    _proteinCtrl.dispose();
    _fatCtrl.dispose();
    _carbsCtrl.dispose();
    for (final c in _ingredientCtrls) {
      c.dispose();
    }
    for (final c in _stepCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _addIngredient() {
    setState(() {
      _ingredientCtrls.add(TextEditingController());
    });
  }

  void _removeIngredient(int index) {
    if (_ingredientCtrls.length > 1) {
      setState(() {
        _ingredientCtrls.removeAt(index).dispose();
      });
    }
  }

  void _addStep() {
    setState(() {
      _stepCtrls.add(TextEditingController());
    });
  }

  void _removeStep(int index) {
    if (_stepCtrls.length > 1) {
      setState(() {
        _stepCtrls.removeAt(index).dispose();
      });
    }
  }

  Future<void> _saveRecipe() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      BrutalistSnackbar.show(context, 'Введите название рецепта', isError: true);
      return;
    }

    final calories = int.tryParse(_caloriesCtrl.text.trim()) ?? 350;
    final protein = int.tryParse(_proteinCtrl.text.trim()) ?? 25;
    final fat = int.tryParse(_fatCtrl.text.trim()) ?? 10;
    final carbs = int.tryParse(_carbsCtrl.text.trim()) ?? 30;

    final ingredients = _ingredientCtrls
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    final steps = _stepCtrls
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    if (ingredients.isEmpty) {
      BrutalistSnackbar.show(context, 'Добавьте хотя бы один ингредиент', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final recipe = CustomRecipe(
        id: '',
        name: name,
        authorId: '',
        goal: _goal,
        calories: calories,
        protein: protein,
        fat: fat,
        carbs: carbs,
        emoji: _selectedEmoji,
        ingredients: ingredients,
        steps: steps,
        createdAt: DateTime.now(),
      );

      await ref.read(recipeServiceProvider).addRecipe(recipe);
      ref.invalidate(customRecipesProvider);

      if (mounted) {
        BrutalistSnackbar.show(context, 'Рецепт «$name» успешно сохранён!', isSuccess: true);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        BrutalistSnackbar.show(context, 'Ошибка сохранения: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('НОВЫЙ РЕЦЕПТ'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Emoji Selector
            Text('ИКОНКА БЛЮДА', style: theme.textTheme.labelMedium),
            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _emojis.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final e = _emojis[i];
                  final isSel = _selectedEmoji == e;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedEmoji = e),
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: isSel ? AppTheme.voltLime : (isDark ? const Color(0xFF131824) : Colors.white),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSel ? AppTheme.voltLime : const Color(0xFF2B384E),
                          width: isSel ? 2 : 1,
                        ),
                      ),
                      child: Center(child: Text(e, style: const TextStyle(fontSize: 24))),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            // Recipe Name
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: 'Название блюда',
                hintText: 'Например: Запечённый лосось с киноа',
                filled: true,
                fillColor: isDark ? const Color(0xFF131824) : Colors.white,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),

            const SizedBox(height: 20),

            // Goal
            Text('ЦЕЛЬ ПИТАНИЯ', style: theme.textTheme.labelMedium),
            const SizedBox(height: 8),
            Row(
              children: HealthGoal.values.map((goal) {
                final isSel = _goal == goal;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _goal = goal),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isSel ? AppTheme.voltLime : (isDark ? const Color(0xFF131824) : Colors.white),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSel ? AppTheme.voltLime : const Color(0xFF2B384E),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(goal.emoji, style: const TextStyle(fontSize: 18)),
                          const SizedBox(height: 4),
                          Text(
                            goal.label,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: isSel ? Colors.black : (isDark ? Colors.white : Colors.black),
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // KBJU Inputs
            Text('КБЖУ НА ПОРЦИЮ', style: theme.textTheme.labelMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _caloriesCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Ккал',
                      filled: true,
                      fillColor: isDark ? const Color(0xFF131824) : Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _proteinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Белки (г)',
                      filled: true,
                      fillColor: isDark ? const Color(0xFF131824) : Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _fatCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Жиры (г)',
                      filled: true,
                      fillColor: isDark ? const Color(0xFF131824) : Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _carbsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Углев. (г)',
                      filled: true,
                      fillColor: isDark ? const Color(0xFF131824) : Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Ingredients
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('ИНГРЕДИЕНТЫ', style: theme.textTheme.labelMedium),
                TextButton.icon(
                  onPressed: _addIngredient,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('ДОБАВИТЬ'),
                ),
              ],
            ),
            ..._ingredientCtrls.asMap().entries.map((entry) {
              final idx = entry.key;
              final ctrl = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ctrl,
                        decoration: InputDecoration(
                          hintText: 'Ингредиент и граммовка',
                          filled: true,
                          fillColor: isDark ? const Color(0xFF131824) : Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.flameOrange),
                      onPressed: () => _removeIngredient(idx),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 20),

            // Preparation steps
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('ШАГИ ПРИГОТОВЛЕНИЯ', style: theme.textTheme.labelMedium),
                TextButton.icon(
                  onPressed: _addStep,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('ДОБАВИТЬ ШАГ'),
                ),
              ],
            ),
            ..._stepCtrls.asMap().entries.map((entry) {
              final idx = entry.key;
              final ctrl = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: AppTheme.voltLime,
                      child: Text('${idx + 1}', style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: ctrl,
                        decoration: InputDecoration(
                          hintText: 'Описание шага...',
                          filled: true,
                          fillColor: isDark ? const Color(0xFF131824) : Colors.white,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.flameOrange),
                      onPressed: () => _removeStep(idx),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 32),

            BrutalistButton(
              label: 'СОХРАНИТЬ РЕЦЕПТ',
              icon: Icons.check_circle_outline_rounded,
              onPressed: _saveRecipe,
              isLoading: _isSaving,
              isFullWidth: true,
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

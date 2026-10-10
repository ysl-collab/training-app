import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:training_app/features/recipes/models/custom_recipe.dart';
import 'package:training_app/features/health/services/kbju_calculator.dart';
import 'package:training_app/shared/services/user_service.dart';

class RecipeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Ref _ref;
  final _uuid = const Uuid();

  RecipeService(this._ref);

  Future<List<CustomRecipe>> loadRecipes() async {
    final user = await _ref.read(currentAppUserProvider.future);
    final uid = user?.uid ?? 'guest';

    List<CustomRecipe> recipes = [];

    // Local cached recipes
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getStringList('custom_recipes_$uid');
      if (cached != null) {
        recipes = cached
            .map((str) => CustomRecipe.fromMap(jsonDecode(str)))
            .toList();
      }
    } catch (e) {
      debugPrint('Error reading local recipes: $e');
    }

    // Try Firestore
    try {
      final snap = await _firestore
          .collection('recipes')
          .where('authorId', isEqualTo: uid)
          .get();

      if (snap.docs.isNotEmpty) {
        final firestoreRecipes =
            snap.docs.map((d) => CustomRecipe.fromMap(d.data())).toList();

        // Merge without duplicates
        final ids = firestoreRecipes.map((r) => r.id).toSet();
        recipes = [
          ...firestoreRecipes,
          ...recipes.where((r) => !ids.contains(r.id)),
        ];
      }
    } catch (e) {
      debugPrint('Firestore load recipes offline: $e');
    }

    // Default sample custom recipe if none
    if (recipes.isEmpty) {
      recipes = [
        CustomRecipe(
          id: 'sample_1',
          name: 'Протеиновые сырники с ягодами',
          authorId: uid,
          goal: HealthGoal.gain_muscle,
          calories: 360,
          protein: 38,
          fat: 8,
          carbs: 24,
          emoji: '🥞',
          ingredients: [
            'Творог 2% (200 г)',
            'Протеин изолят (1 скуп / 30 г)',
            'Яйцо (1 шт)',
            'Рисовая мука (2 ст. л.)',
            'Свежая черника (50 г)',
          ],
          steps: [
            'Смешать творог, протеин, яйцо и муку до однородности',
            'Сформировать небольшие сырники',
            'Обжарить на антипригарной сковороде по 3 минуты с каждой стороны',
            'Подавать со свежими ягодами',
          ],
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
      ];
      await _saveLocally(uid, recipes);
    }

    return recipes;
  }

  Future<void> addRecipe(CustomRecipe recipe) async {
    final user = await _ref.read(currentAppUserProvider.future);
    final uid = user?.uid ?? 'guest';

    final fullRecipe = CustomRecipe(
      id: recipe.id.isEmpty ? _uuid.v4() : recipe.id,
      name: recipe.name,
      authorId: uid,
      goal: recipe.goal,
      calories: recipe.calories,
      protein: recipe.protein,
      fat: recipe.fat,
      carbs: recipe.carbs,
      emoji: recipe.emoji,
      ingredients: recipe.ingredients,
      steps: recipe.steps,
      createdAt: DateTime.now(),
    );

    // Save locally
    final current = await loadRecipes();
    final updated = [fullRecipe, ...current];
    await _saveLocally(uid, updated);

    // Sync to Firestore
    try {
      await _firestore
          .collection('recipes')
          .doc(fullRecipe.id)
          .set(fullRecipe.toMap());
    } catch (e) {
      debugPrint('Firestore save recipe offline: $e');
    }
  }

  Future<void> deleteRecipe(String recipeId) async {
    final user = await _ref.read(currentAppUserProvider.future);
    final uid = user?.uid ?? 'guest';

    final current = await loadRecipes();
    final updated = current.where((r) => r.id != recipeId).toList();
    await _saveLocally(uid, updated);

    try {
      await _firestore.collection('recipes').doc(recipeId).delete();
    } catch (e) {
      debugPrint('Firestore delete recipe offline: $e');
    }
  }

  Future<void> _saveLocally(String uid, List<CustomRecipe> recipes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'custom_recipes_$uid',
        recipes.map((r) => jsonEncode(r.toMap())).toList(),
      );
    } catch (e) {
      debugPrint('Error saving local recipes: $e');
    }
  }
}

final recipeServiceProvider = Provider<RecipeService>((ref) {
  return RecipeService(ref);
});

final customRecipesProvider =
    FutureProvider.autoDispose<List<CustomRecipe>>((ref) async {
  final service = ref.watch(recipeServiceProvider);
  return service.loadRecipes();
});

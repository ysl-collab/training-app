import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../services/kbju_calculator.dart';
import '../../../../shared/services/user_service.dart';
import '../../../../shared/services/pedometer_service.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../../../core/theme/app_theme.dart';
import 'package:training_app/features/recipes/services/recipe_service.dart';
import 'package:training_app/features/recipes/presentation/screens/create_recipe_screen.dart';

class HealthScreen extends ConsumerStatefulWidget {
  const HealthScreen({super.key});

  @override
  ConsumerState<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends ConsumerState<HealthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  // КБЖУ form
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  bool _isMale = true;
  ActivityLevel _activity = ActivityLevel.moderate;
  HealthGoal _goal = HealthGoal.maintain;
  KbjuResult? _result;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _prefillFromProfile();
  }

  Future<void> _prefillFromProfile() async {
    final user = await ref.read(currentAppUserProvider.future);
    if (user != null) {
      if (user.weight != null) _weightCtrl.text = user.weight!.toString();
      if (user.height != null) _heightCtrl.text = user.height!.toString();
      if (user.age != null) _ageCtrl.text = user.age!.toString();
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ЗДОРОВЬЕ'),
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: theme.colorScheme.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1),
          tabs: const [
            Tab(text: 'КБЖУ'),
            Tab(text: 'РЕЦЕПТЫ'),
            Tab(text: 'АКТИВНОСТЬ'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildKbjuTab(theme),
          _buildRecipesTab(theme),
          _buildActivityTab(theme),
        ],
      ),
    );
  }

  // ─── КБЖУ Tab ─────────────────────────────────────────────────────────────
  Widget _buildKbjuTab(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('КАЛЬКУЛЯТОР КБЖУ', style: theme.textTheme.labelLarge),
          const SizedBox(height: 16),

          // Gender toggle
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isMale = true),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _isMale ? theme.colorScheme.primary : Colors.transparent,
                      border: Border.all(color: theme.colorScheme.primary, width: 2),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.male, color: _isMale ? theme.colorScheme.onPrimary : null, size: 18),
                        const SizedBox(width: 8),
                        Text('МУЖЧИНА', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _isMale ? theme.colorScheme.onPrimary : null)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 1),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isMale = false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: !_isMale ? theme.colorScheme.primary : Colors.transparent,
                      border: Border.all(color: theme.colorScheme.primary, width: 2),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.female, color: !_isMale ? theme.colorScheme.onPrimary : null, size: 18),
                        const SizedBox(width: 8),
                        Text('ЖЕНЩИНА', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: !_isMale ? theme.colorScheme.onPrimary : null)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Body metrics
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _weightCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'ВЕС (кг)'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _heightCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'РОСТ (см)'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _ageCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'ВОЗРАСТ'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Activity level
          Text('УРОВЕНЬ АКТИВНОСТИ', style: theme.textTheme.labelMedium),
          const SizedBox(height: 8),
          ...ActivityLevel.values.map((level) => GestureDetector(
            onTap: () => setState(() => _activity = level),
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: _activity == level ? theme.colorScheme.primary : Colors.transparent,
                border: Border.all(color: theme.colorScheme.primary, width: 1.5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(level.label, style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: _activity == level ? theme.colorScheme.onPrimary : null,
                        )),
                        Text(level.description, style: TextStyle(
                          fontSize: 11,
                          color: _activity == level
                              ? theme.colorScheme.onPrimary.withOpacity(0.7)
                              : theme.textTheme.bodySmall?.color,
                        )),
                      ],
                    ),
                  ),
                  if (_activity == level)
                    Icon(Icons.check, color: theme.colorScheme.onPrimary, size: 18),
                ],
              ),
            ),
          )),

          const SizedBox(height: 20),

          // Goal
          Text('ЦЕЛЬ', style: theme.textTheme.labelMedium),
          const SizedBox(height: 8),
          Row(
            children: HealthGoal.values.map((goal) {
              final isSelected = _goal == goal;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _goal = goal),
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isSelected ? theme.colorScheme.primary : Colors.transparent,
                      border: Border.all(color: theme.colorScheme.primary, width: 1.5),
                    ),
                    child: Column(
                      children: [
                        Text(goal.emoji, style: const TextStyle(fontSize: 20)),
                        const SizedBox(height: 4),
                        Text(
                          goal.label,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? theme.colorScheme.onPrimary : null,
                            letterSpacing: 0.5,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 24),

          BrutalistButton(
            label: 'РАССЧИТАТЬ',
            onPressed: _calculate,
            isFullWidth: true,
          ),

          if (_result != null) ...[
            const SizedBox(height: 24),
            _buildResult(theme, _result!),
          ],
        ],
      ).animate().fadeIn(),
    );
  }

  void _calculate() {
    final w = double.tryParse(_weightCtrl.text);
    final h = double.tryParse(_heightCtrl.text);
    final a = int.tryParse(_ageCtrl.text);

    if (w == null || h == null || a == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните все поля')),
      );
      return;
    }

    setState(() {
      _result = KbjuCalculator.calculate(
        weight: w,
        height: h,
        age: a,
        isMale: _isMale,
        activity: _activity,
        goal: _goal,
      );
    });
  }

  Widget _buildResult(ThemeData theme, KbjuResult result) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.primary, width: 2.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ВАША НОРМА', style: theme.textTheme.labelLarge),
          const SizedBox(height: 20),

          // Calories big
          Center(
            child: Column(
              children: [
                Text(
                  result.calories.toString(),
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.primary,
                    letterSpacing: -3,
                  ),
                ),
                Text('ККАЛ / ДЕНЬ', style: theme.textTheme.labelSmall),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Macros
          Row(
            children: [
              _MacroBox(label: 'БЕЛКИ', value: result.protein, unit: 'г', color: const Color(0xFFFF3B00)),
              const SizedBox(width: 8),
              _MacroBox(label: 'ЖИРЫ', value: result.fat, unit: 'г', color: const Color(0xFFFFE500)),
              const SizedBox(width: 8),
              _MacroBox(label: 'УГЛЕВОДЫ', value: result.carbs, unit: 'г', color: const Color(0xFF00FF41)),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Базовый метаболизм (BMR)', style: theme.textTheme.bodySmall),
              Text('${result.bmr} ккал', style: theme.textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Суточные расходы (TDEE)', style: theme.textTheme.bodySmall),
              Text('${result.tdee} ккал', style: theme.textTheme.labelMedium),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0);
  }

  // ─── Recipes Tab ───────────────────────────────────────────────────────────
  Widget _buildRecipesTab(ThemeData theme) {
    final customRecipesAsync = ref.watch(customRecipesProvider);
    final standardRecipes = _getRecipes();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Create Recipe Button
          BrutalistButton(
            label: '+ СОЗДАТЬ СВОЙ РЕЦЕПТ',
            icon: Icons.add_circle_outline_rounded,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CreateRecipeScreen()),
              );
            },
            isFullWidth: true,
          ),
          const SizedBox(height: 24),

          // Custom Recipes Section
          customRecipesAsync.when(
            data: (customList) {
              if (customList.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: AppTheme.voltLime, size: 20),
                      const SizedBox(width: 8),
                      Text('МОИ АВТОРСКИЕ РЕЦЕПТЫ (${customList.length})', style: theme.textTheme.labelMedium),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...customList.map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _RecipeCard(
                          recipe: Recipe(
                            name: r.name,
                            goal: r.goal,
                            calories: r.calories,
                            protein: r.protein,
                            fat: r.fat,
                            carbs: r.carbs,
                            emoji: r.emoji,
                            ingredients: r.ingredients,
                            steps: r.steps,
                          ),
                          isCustom: true,
                          onDelete: () async {
                            await ref.read(recipeServiceProvider).deleteRecipe(r.id);
                            ref.invalidate(customRecipesProvider);
                            if (mounted) BrutalistSnackbar.show(context, 'Рецепт удалён');
                          },
                        ),
                      )),
                  const SizedBox(height: 16),
                ],
              );
            },
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
            error: (_, __) => const SizedBox.shrink(),
          ),

          // Standard Catalog Recipes
          Text('РЕКОМЕНДОВАННЫЕ РЕЦЕПТЫ', style: theme.textTheme.labelMedium),
          const SizedBox(height: 12),
          ...standardRecipes.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _RecipeCard(recipe: r),
              )),
        ],
      ),
    );
  }

  // ─── Activity Tab ──────────────────────────────────────────────────────────
  Widget _buildActivityTab(ThemeData theme) {
    final stepsAsync = ref.watch(pedometerProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: stepsAsync.when(
        data: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('АКТИВНОСТЬ СЕГОДНЯ', style: theme.textTheme.labelLarge),
            const SizedBox(height: 16),

            // Big step counter
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                border: Border.all(color: theme.colorScheme.primary, width: 2),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  Icon(Icons.directions_walk, size: 44, color: theme.colorScheme.onPrimary),
                  const SizedBox(height: 12),
                  Text(
                    data.steps.toString(),
                    style: TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.onPrimary,
                      letterSpacing: -3,
                    ),
                  ),
                  Text('ШАГОВ', style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onPrimary.withOpacity(0.7),
                    letterSpacing: 4,
                  )),
                  const SizedBox(height: 20),

                  // Progress bar
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (data.steps / 10000).clamp(0.0, 1.0),
                          backgroundColor: theme.colorScheme.onPrimary.withOpacity(0.2),
                          color: const Color(0xFFFFE500),
                          minHeight: 10,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${data.steps} / 10 000 шагов до дневной цели',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onPrimary.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: _StatsCard(
                    label: 'РАСХОД ЭНЕРГИИ',
                    value: '${data.calories}',
                    unit: 'ккал',
                    icon: Icons.local_fire_department_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatsCard(
                    label: 'ДИСТАНЦИЯ',
                    value: data.distanceKm.toStringAsFixed(1),
                    unit: 'км',
                    icon: Icons.straighten_outlined,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // 7-day Activity Chart
            Text('ИСТОРИЯ АКТИВНОСТИ (7 ДНЕЙ)', style: theme.textTheme.labelMedium),
            const SizedBox(height: 12),
            Container(
              height: 180,
              padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark ? const Color(0xFF131824) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: theme.brightness == Brightness.dark ? const Color(0xFF253147) : const Color(0xFFE2E8F0),
                ),
              ),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 12000,
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (val, meta) {
                          const days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
                          final idx = val.toInt() % days.length;
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              days[idx],
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8)),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: List.generate(7, (i) {
                    final keys = data.history7Days.keys.toList();
                    final steps = (i < keys.length) ? (data.history7Days[keys[i]] ?? 4000) : 5000 + i * 800;
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: steps.toDouble().clamp(0, 12000),
                          color: i == 6 ? AppTheme.voltLime : AppTheme.flameOrange,
                          width: 14,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Tips
            _buildTips(theme),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 16),
              const Text('Нет доступа к шагомеру'),
              const SizedBox(height: 8),
              const Text('Разрешите доступ к физической активности в настройках', textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTips(ThemeData theme) {
    final tips = [
      ('💧', 'Пейте воду', '8 стаканов в день для оптимального метаболизма'),
      ('😴', 'Сон', '7-9 часов для восстановления мышц'),
      ('🥗', 'Питание', 'Белок при каждом приёме пищи'),
      ('⏰', 'Режим', 'Ешьте каждые 3-4 часа'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('СОВЕТЫ', style: theme.textTheme.labelLarge),
        const SizedBox(height: 12),
        ...tips.map((t) => Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor, width: 1.5),
          ),
          child: Row(
            children: [
              Text(t.$1, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.$2, style: theme.textTheme.titleSmall),
                    Text(t.$3, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        )),
      ],
    );
  }

  List<Recipe> _getRecipes() {
    return [
      Recipe(
        name: 'Куриная грудка с овощами',
        goal: HealthGoal.lose_weight,
        calories: 320,
        protein: 45,
        fat: 8,
        carbs: 18,
        emoji: '🍗',
        ingredients: ['Куриная грудка 200г', 'Брокколи 150г', 'Морковь 80г', 'Оливковое масло 1 ч.л.', 'Специи по вкусу'],
        steps: ['Куриную грудку нарезать, приправить специями', 'Обжарить 5 мин на среднем огне', 'Добавить овощи, тушить 10 мин', 'Подавать горячим'],
      ),
      Recipe(
        name: 'Овсяная каша с бананом',
        goal: HealthGoal.gain_muscle,
        calories: 420,
        protein: 14,
        fat: 7,
        carbs: 78,
        emoji: '🥣',
        ingredients: ['Овсяные хлопья 100г', 'Молоко 200мл', 'Банан 1 шт', 'Мёд 1 ч.л.', 'Орехи 20г'],
        steps: ['Залить хлопья горячим молоком', 'Варить 5 мин', 'Добавить нарезанный банан', 'Украсить орехами и мёдом'],
      ),
      Recipe(
        name: 'Омлет с лососем',
        goal: HealthGoal.maintain,
        calories: 380,
        protein: 38,
        fat: 22,
        carbs: 4,
        emoji: '🍳',
        ingredients: ['Яйца 3 шт', 'Лосось 80г', 'Зелёный лук', 'Молоко 50мл', 'Соль, перец'],
        steps: ['Взбить яйца с молоком и специями', 'Обжарить на средней сковороде', 'Добавить лосось в середину', 'Сложить пополам, подавать'],
      ),
      Recipe(
        name: 'Протеиновый смузи',
        goal: HealthGoal.gain_muscle,
        calories: 480,
        protein: 40,
        fat: 10,
        carbs: 58,
        emoji: '🥤',
        ingredients: ['Протеиновый порошок 1 скуп', 'Молоко 300мл', 'Банан 1 шт', 'Арахисовое масло 2 ст.л.', 'Овсяные хлопья 40г'],
        steps: ['Все ингредиенты в блендер', 'Взбить до однородности', 'Подавать сразу'],
      ),
      Recipe(
        name: 'Греческий салат с тунцом',
        goal: HealthGoal.lose_weight,
        calories: 290,
        protein: 32,
        fat: 14,
        carbs: 8,
        emoji: '🥗',
        ingredients: ['Тунец консервированный 150г', 'Помидоры 2 шт', 'Огурец 1 шт', 'Маслины 50г', 'Фета 50г', 'Оливковое масло'],
        steps: ['Нарезать овощи крупными кусками', 'Добавить тунец и маслины', 'Посыпать фетой', 'Заправить маслом'],
      ),
      Recipe(
        name: 'Рисовая каша с курицей',
        goal: HealthGoal.athlete,
        calories: 550,
        protein: 42,
        fat: 8,
        carbs: 76,
        emoji: '🍚',
        ingredients: ['Рис 150г', 'Куриное бедро 200г', 'Соевый соус 2 ст.л.', 'Имбирь', 'Зелёный лук'],
        steps: ['Сварить рис', 'Куриное мясо нарезать, обжарить', 'Добавить соус и имбирь', 'Смешать с рисом, посыпать луком'],
      ),
    ];
  }
}

class _MacroBox extends StatelessWidget {
  final String label;
  final int value;
  final String unit;
  final Color color;

  const _MacroBox({required this.label, required this.value, required this.unit, required this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: color, width: 2),
        ),
        child: Column(
          children: [
            Text(
              '$value$unit',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color),
            ),
            Text(label, style: theme.textTheme.labelSmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;

  const _StatsCard({required this.label, required this.value, required this.unit, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.primary, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 24),
          const SizedBox(height: 12),
          Text(
            value,
            style: theme.textTheme.displaySmall,
          ),
          Text(unit, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}

class Recipe {
  final String name;
  final HealthGoal goal;
  final int calories;
  final int protein;
  final int fat;
  final int carbs;
  final String emoji;
  final List<String> ingredients;
  final List<String> steps;

  const Recipe({
    required this.name,
    required this.goal,
    required this.calories,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.emoji,
    required this.ingredients,
    required this.steps,
  });
}

class _RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final bool isCustom;
  final VoidCallback? onDelete;

  const _RecipeCard({
    required this.recipe,
    this.isCustom = false,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark ? const Color(0xFF131824) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isCustom
              ? AppTheme.voltLime.withValues(alpha: 0.5)
              : (theme.brightness == Brightness.dark ? const Color(0xFF253147) : const Color(0xFFE2E8F0)),
          width: isCustom ? 1.5 : 1,
        ),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: const RoundedRectangleBorder(side: BorderSide.none),
        collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isCustom ? AppTheme.voltLime.withValues(alpha: 0.15) : const Color(0xFF1B2333),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(child: Text(recipe.emoji, style: const TextStyle(fontSize: 26))),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                recipe.name,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
            ),
            if (isCustom)
              Container(
                margin: const EdgeInsets.only(left: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.voltLime,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'АВТОРСКИЙ',
                  style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 9),
                ),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              _MacroChip('Б: ${recipe.protein}г'),
              _MacroChip('Ж: ${recipe.fat}г'),
              _MacroChip('У: ${recipe.carbs}г'),
              _MacroChip('${recipe.calories} ккал'),
            ],
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                const SizedBox(height: 8),
                Text('ИНГРЕДИЕНТЫ', style: theme.textTheme.labelMedium),
                const SizedBox(height: 8),
                ...recipe.ingredients.map((i) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(width: 5, height: 5, decoration: const BoxDecoration(color: AppTheme.voltLime, shape: BoxShape.circle)),
                      const SizedBox(width: 10),
                      Text(i, style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                )),
                const SizedBox(height: 16),
                Text('ПРИГОТОВЛЕНИЕ', style: theme.textTheme.labelMedium),
                const SizedBox(height: 8),
                ...recipe.steps.asMap().entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: AppTheme.voltLime,
                        child: Text('${e.key + 1}', style: const TextStyle(fontSize: 10, color: Colors.black, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(e.value, style: const TextStyle(fontSize: 13, height: 1.35))),
                    ],
                  ),
                )),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          BrutalistSnackbar.show(
                            context,
                            '«${recipe.name}» (${recipe.calories} ккал) добавлен в дневник питания!',
                            isSuccess: true,
                          );
                        },
                        icon: const Icon(Icons.bookmark_add_rounded, size: 18),
                        label: const Text('В ДНЕВНИК КБЖУ', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.voltLime,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    if (isCustom && onDelete != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.flameOrange),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  final String text;

  const _MacroChip(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor, width: 1),
      ),
      child: Text(text, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w600)),
    );
  }
}

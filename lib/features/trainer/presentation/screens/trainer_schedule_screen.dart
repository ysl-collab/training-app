import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../shared/services/user_service.dart';
import '../../../../shared/models/trainer.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/api_providers.dart';
import '../../../../data/models/schedule_grid_model.dart';

class TrainerScheduleScreen extends ConsumerStatefulWidget {
  const TrainerScheduleScreen({super.key});

  @override
  ConsumerState<TrainerScheduleScreen> createState() => _TrainerScheduleScreenState();
}

class _TrainerScheduleScreenState extends ConsumerState<TrainerScheduleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, List<TimeSlot>> _schedule = {};
  int _selectedDeadlineHours = 2;

  static const _dayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  static const _dayLabels = [
    'Понедельник',
    'Вторник',
    'Среда',
    'Четверг',
    'Пятница',
    'Суббота',
    'Воскресенье'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        title: const Text(
          'ГРАФИК И ДЕДЛАЙНЫ',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: isDark ? Colors.white : Colors.black,
          indicatorWeight: 2.5,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: theme.colorScheme.onSurface,
          unselectedLabelColor: theme.colorScheme.outline,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: const [
            Tab(text: 'СЕТКА ЗАПИСИ'),
            Tab(text: 'ПЕРЕРЫВЫ И ОТДЫХ'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildWeeklyGridTab(theme),
          _buildBreaksTab(theme),
        ],
      ),
    );
  }

  // ─── TAB 1: WEEKLY DEADLINE GRID (Section 4) ──────────────────────────────
  Widget _buildWeeklyGridTab(ThemeData theme) {
    final gridAsync = ref.watch(trainerGridProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(trainerGridProvider),
      child: gridAsync.when(
        data: (grid) => _buildGridContent(theme, grid),
        loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        error: (e, _) => _buildFallbackScheduleView(theme),
      ),
    );
  }

  Widget _buildGridContent(ThemeData theme, ScheduleGridResponse grid) {
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Deadline Cutoff Banner (Translucent, No Border)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 20,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'ДЕДЛАЙН ЗАКРЫТИЯ ЗАПИСИ',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Клиенты не смогут записаться позже, чем за указанное время до начала слота:',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.textTheme.bodySmall?.color,
                  ),
                ),
                const SizedBox(height: 14),
                // Quick deadline selector pills (Borderless)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [1, 2, 3, 4, 6, 12].map((hours) {
                    final isSel = _selectedDeadlineHours == hours;
                    return GestureDetector(
                      onTap: () async {
                        setState(() => _selectedDeadlineHours = hours);
                        try {
                          await ref.read(trainerApiServiceProvider).setGridDeadline(
                                deadlineHours: hours,
                                dayOfWeek: 'all',
                              );
                          if (mounted) {
                            BrutalistSnackbar.show(
                              context,
                              'Дедлайн установлен: за $hours ч до тренировки',
                              isSuccess: true,
                            );
                          }
                        } catch (_) {}
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSel
                              ? (isDark ? Colors.white : Colors.black)
                              : (isDark
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : Colors.black.withValues(alpha: 0.05)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'За $hours ч',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                            color: isSel
                                ? (isDark ? Colors.black : Colors.white)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Days & Slots
          Text(
            'РАБОЧИЕ ИНТЕРВАЛЫ ПО ДНЯМ',
            style: theme.textTheme.labelLarge?.copyWith(letterSpacing: 0.5),
          ),
          const SizedBox(height: 12),

          ...grid.days.map((day) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        day.dayName.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      const Spacer(),
                      Text(
                        '${day.activeSlotsCount} активных слотов',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.textTheme.bodySmall?.color,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Slots pills
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: day.slots.map((slot) {
                      final isActive = slot.isActive;
                      return GestureDetector(
                        onTap: () async {
                          setState(() {
                            slot.isActive = !slot.isActive;
                          });
                          try {
                            await ref.read(trainerApiServiceProvider).toggleGridSlot(
                                  dayOfWeek: day.dayKey,
                                  startTime: slot.startTime,
                                  endTime: slot.endTime,
                                  isActive: slot.isActive,
                                  deadlineHours: _selectedDeadlineHours,
                                );
                          } catch (_) {}
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isActive
                                ? (isDark ? Colors.white : Colors.black)
                                : (isDark
                                    ? Colors.white.withValues(alpha: 0.06)
                                    : Colors.black.withValues(alpha: 0.04)),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            '${slot.startTime} - ${slot.endTime}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                              color: isActive
                                  ? (isDark ? Colors.black : Colors.white)
                                  : theme.colorScheme.outline,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ─── TAB 2: BREAKS & REST RANGES (Section 5) ──────────────────────────────
  Widget _buildBreaksTab(ThemeData theme) {
    final breaksAsync = ref.watch(trainerBreaksProvider);
    final isDark = theme.brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(trainerBreaksProvider),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Add Break Action Card (Borderless, Translucent)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Управление отдыхом',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Добавьте обеденный перерыв или отпуск — слоты автоматически закроются для клиентов.',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: () => _showAddBreakDialog(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('ДОБАВИТЬ'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Text(
              'ТЕКУЩИЕ ПЕРЕРЫВЫ И ОТПУСКА',
              style: theme.textTheme.labelLarge?.copyWith(letterSpacing: 0.5),
            ),
            const SizedBox(height: 12),

            breaksAsync.when(
              data: (breaksList) {
                if (breaksList.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.coffee_outlined,
                              size: 40, color: theme.colorScheme.outline),
                          const SizedBox(height: 12),
                          Text(
                            'У вас пока нет установленных перерывов',
                            style: TextStyle(
                              color: theme.colorScheme.outline,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  children: breaksList.map((item) {
                    String subtitle = '';
                    if (item.isDaily && item.startTime != null && item.endTime != null) {
                      subtitle = 'Ежедневно: ${item.startTime} - ${item.endTime}';
                    } else if (item.isDateRange && item.startsAt != null && item.endsAt != null) {
                      final fmt = DateFormat('dd.MM.yyyy');
                      subtitle = 'Период: ${fmt.format(item.startsAt!)} — ${fmt.format(item.endsAt!)}';
                    } else if (item.dayOfWeek != null) {
                      subtitle = 'Каждую неделю (${item.dayOfWeek}): ${item.startTime ?? ''} - ${item.endTime ?? ''}';
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.1)
                                  : Colors.black.withValues(alpha: 0.05),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              item.isDateRange ? Icons.flight_takeoff : Icons.access_time_rounded,
                              size: 18,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                                if (subtitle.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.textTheme.bodySmall?.color,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                            onPressed: () async {
                              try {
                                await ref
                                    .read(trainerApiServiceProvider)
                                    .deleteTrainerBreak(item.id);
                                ref.invalidate(trainerBreaksProvider);
                                if (context.mounted) {
                                  BrutalistSnackbar.show(context, 'Перерыв удален', isSuccess: true);
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  BrutalistSnackbar.show(context, 'Ошибка: $e', isError: true);
                                }
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (e, _) => Center(child: Text('Ошибка загрузки: $e')),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddBreakDialog(BuildContext context) {
    final titleCtrl = TextEditingController(text: 'Обеденный перерыв');
    String type = 'daily_recurring';
    String startTime = '13:00';
    String endTime = '14:00';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: Theme.of(ctx).brightness == Brightness.dark
                ? const Color(0xFF1C1C1E)
                : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'ДОБАВИТЬ ПЕРЕРЫВ',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Название перерыва',
                  hintText: 'Например: Обед или Отпуск',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: ctx,
                          initialTime: const TimeOfDay(hour: 13, minute: 0),
                        );
                        if (t != null) {
                          setModalState(() {
                            startTime =
                                '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                          });
                        }
                      },
                      child: Text('Начало: $startTime'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final t = await showTimePicker(
                          context: ctx,
                          initialTime: const TimeOfDay(hour: 14, minute: 0),
                        );
                        if (t != null) {
                          setModalState(() {
                            endTime =
                                '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                          });
                        }
                      },
                      child: Text('Конец: $endTime'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      await ref.read(trainerApiServiceProvider).createTrainerBreak(
                            title: titleCtrl.text.trim(),
                            type: type,
                            startTime: startTime,
                            endTime: endTime,
                          );
                      ref.invalidate(trainerBreaksProvider);
                      if (context.mounted) {
                        BrutalistSnackbar.show(context, 'Перерыв успешно добавлен', isSuccess: true);
                      }
                    } catch (e) {
                      if (context.mounted) {
                        BrutalistSnackbar.show(context, 'Ошибка: $e', isError: true);
                      }
                    }
                  },
                  child: const Text('СОХРАНИТЬ'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Fallback Schedule Screen (Firestore / Offline) ───────────────────────
  Widget _buildFallbackScheduleView(ThemeData theme) {
    final uid = ref.watch(currentAppUserProvider).value?.uid ?? '';
    final trainerAsync = ref.watch(trainerByUidProvider(uid));

    return trainerAsync.when(
      data: (trainer) {
        if (trainer != null && _schedule.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _schedule = Map.from(trainer.schedule));
          });
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._dayKeys.asMap().entries.map((entry) {
                final i = entry.key;
                final day = entry.value;
                final slots = _schedule[day] ?? [];
                final isEnabled = slots.isNotEmpty;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            _dayLabels[i].toUpperCase(),
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                          ),
                          const Spacer(),
                          Switch(
                            value: isEnabled,
                            onChanged: (val) {
                              setState(() {
                                if (val) {
                                  _schedule[day] = [
                                    const TimeSlot(startTime: '09:00', endTime: '10:00'),
                                    const TimeSlot(startTime: '10:00', endTime: '11:00'),
                                    const TimeSlot(startTime: '11:00', endTime: '12:00'),
                                  ];
                                } else {
                                  _schedule.remove(day);
                                }
                              });
                            },
                          ),
                        ],
                      ),
                      if (isEnabled) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: slots.map((s) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                s.toString(),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.onPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/models/app_user.dart';
import '../../../../shared/services/club_service.dart';
import '../../../../core/theme/app_theme.dart';

class AdminHomeWidget extends ConsumerWidget {
  final AppUser user;

  const AdminHomeWidget({super.key, required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final clubsAsync = ref.watch(adminClubsProvider(user.uid));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Stats grid
        _buildStatsGrid(context, theme, clubsAsync),
        const SizedBox(height: 24),

        // Quick actions
        _SectionHeader(title: 'БЫСТРЫЕ ДЕЙСТВИЯ'),
        const SizedBox(height: 12),
        _buildQuickActions(context, theme),
        const SizedBox(height: 24),

        // Clubs list
        _SectionHeader(
          title: 'МОИ КЛУБЫ',
          action: TextButton(
            onPressed: () => context.push('/admin/clubs'),
            child: const Text('ВСЕ →'),
          ),
        ),
        const SizedBox(height: 12),
        clubsAsync.when(
          data: (clubs) => clubs.isEmpty
              ? _EmptyCard(
                  icon: Icons.sports_outlined,
                  text: 'Нет клубов. Создайте первый!',
                  actionLabel: 'СОЗДАТЬ КЛУБ',
                  onAction: () => context.push('/admin/clubs/new'),
                )
              : Column(
                  children: clubs
                      .take(3)
                      .map((c) => _ClubCard(club: c))
                      .toList(),
                ),
          loading: () => const _CardShimmer(),
          error: (e, _) => Text('Ошибка: $e'),
        ),
      ],
    );
  }

  Widget _buildStatsGrid(BuildContext context, ThemeData theme, AsyncValue clubs) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.4,
      children: [
        _StatCard(
          value: clubs.value?.length.toString() ?? '-',
          label: 'КЛУБОВ',
          icon: Icons.sports_outlined,
        ),
        _StatCard(
          value: clubs.value
              ?.fold<int>(0, (sum, c) => sum + c.trainerIds.length)
              .toString() ?? '-',
          label: 'ТРЕНЕРОВ',
          icon: Icons.person_outlined,
        ),
        const _StatCard(value: '—', label: 'ЗАПИСЕЙ\nСЕГОДНЯ', icon: Icons.calendar_today_outlined),
        const _StatCard(value: '—', label: 'ВЫРУЧКА\nМЕСЯЦ', icon: Icons.bar_chart_outlined),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildQuickActions(BuildContext context, ThemeData theme) {
    final actions = [
      (Icons.add_business_outlined, 'СОЗДАТЬ КЛУБ', () => context.push('/admin/clubs/new')),
      (Icons.person_add_outlined, 'ДОБАВИТЬ ТРЕНЕРА', () => context.push('/admin/clubs')),
      (Icons.list_alt_outlined, 'МОИ КЛУБЫ', () => context.push('/admin/clubs')),
    ];

    return SizedBox(
      height: 80,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: actions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final (icon, label, onTap) = actions[i];
          return GestureDetector(
            onTap: onTap,
            child: Container(
              width: 130,
              padding: const EdgeInsets.all(12),
              decoration: AppTheme.glassBoxDecoration(context: context, radius: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 20),
                  Text(label, style: theme.textTheme.labelSmall),
                ],
              ),
            ),
          );
        },
      ),
    ).animate(delay: 200.ms).fadeIn();
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? action;

  const _SectionHeader({required this.title, this.action});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(title, style: theme.textTheme.labelLarge),
        ),
        if (action != null) action!,
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _StatCard({required this.value, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: theme.textTheme.headlineLarge),
              Text(label, style: theme.textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClubCard extends StatelessWidget {
  final dynamic club;

  const _ClubCard({required this.club});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
      child: Row(
        children: [
          Text(club.sport.emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(club.name, style: theme.textTheme.titleMedium),
                Text(
                  '${club.city} · ${club.trainerIds.length} тренеров',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, size: 20),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyCard({required this.icon, required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
      child: Column(
        children: [
          Icon(icon, size: 40, color: theme.colorScheme.outline),
          const SizedBox(height: 16),
          Text(text, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _CardShimmer extends StatelessWidget {
  const _CardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 18),
    );
  }
}

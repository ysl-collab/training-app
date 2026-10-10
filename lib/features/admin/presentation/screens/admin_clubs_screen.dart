import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/services/club_service.dart';
import '../../../../shared/services/user_service.dart';
import '../../../../shared/models/club.dart';
import '../../../../shared/widgets/brutalist_button.dart';

class AdminClubsScreen extends ConsumerWidget {
  const AdminClubsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final userAsync = ref.watch(currentAppUserProvider);

    return userAsync.when(
      data: (user) {
        if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

        final clubsAsync = ref.watch(adminClubsProvider(user.uid));

        return Scaffold(
          appBar: AppBar(
            title: const Text('МОИ КЛУБЫ'),
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () => context.push('/admin/clubs/new'),
              ),
            ],
          ),
          body: clubsAsync.when(
            data: (clubs) => clubs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🏟️', style: TextStyle(fontSize: 56)),
                        const SizedBox(height: 16),
                        Text('Нет клубов', style: theme.textTheme.headlineSmall),
                        const SizedBox(height: 24),
                        BrutalistButton(
                          label: 'СОЗДАТЬ КЛУБ',
                          onPressed: () => context.push('/admin/clubs/new'),
                          icon: Icons.add,
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: clubs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (ctx, i) => _AdminClubCard(
                      club: clubs[i],
                      onEdit: () => context.push('/admin/clubs/${clubs[i].id}/edit'),
                      onOpen: () => context.push('/catalog/club/${clubs[i].id}'),
                    ).animate(delay: Duration(milliseconds: i * 60)).fadeIn(),
                  ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Ошибка: $e')),
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => context.push('/admin/clubs/new'),
            child: const Icon(Icons.add),
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
    );
  }
}

class _AdminClubCard extends StatelessWidget {
  final Club club;
  final VoidCallback onEdit;
  final VoidCallback onOpen;

  const _AdminClubCard({required this.club, required this.onEdit, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.primary, width: 2),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(club.sport.emoji, style: const TextStyle(fontSize: 36)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(club.name, style: theme.textTheme.headlineSmall),
                      Text('${club.sport.label} · ${club.city}', style: theme.textTheme.bodySmall),
                      const SizedBox(height: 4),
                      Text('${club.trainerIds.length} тренеров · ${club.priceList.length} услуг', style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 0),

          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: onOpen,
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('ПРОСМОТР'),
                ),
              ),
              Container(width: 1, height: 40, color: theme.dividerColor),
              Expanded(
                child: TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('РЕДАКТИРОВАТЬ'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

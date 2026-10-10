import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../shared/services/user_service.dart';
import '../../../../shared/models/app_user.dart';
import '../widgets/admin_home_widget.dart';
import '../widgets/trainer_home_widget.dart';
import '../widgets/client_home_widget.dart';
import '../../../../core/widgets/my_trainings_logo.dart';
import '../../../../shared/services/notification_service.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentAppUserProvider);
    final firebaseUser = ref.watch(currentUserProvider);

    AppUser getFallback() => AppUser(
          uid: firebaseUser?.id.toString() ?? 'guest',
          email: firebaseUser?.email ?? '',
          name: (firebaseUser?.name != null && firebaseUser!.name.isNotEmpty)
              ? firebaseUser.name
              : (firebaseUser?.email.isNotEmpty == true
                  ? firebaseUser!.email.split('@').first
                  : 'Спортсмен'),
          role: UserRole.client,
          createdAt: DateTime.now(),
        );

    return userAsync.when(
      data: (user) => _HomeContent(user: user ?? getFallback()),
      loading: () => _HomeContent(user: getFallback()),
      error: (_, __) => _HomeContent(user: getFallback()),
    );
  }
}


class _HomeContent extends StatelessWidget {
  final AppUser user;

  const _HomeContent({required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: _buildAppBar(context, theme, user),
      body: RefreshIndicator(
        onRefresh: () async {},
        color: theme.colorScheme.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting
              _buildGreeting(context, theme, user),
              const SizedBox(height: 24),

              // Role-specific content
              switch (user.role) {
                UserRole.admin => AdminHomeWidget(user: user),
                UserRole.trainer => TrainerHomeWidget(user: user),
                UserRole.client => ClientHomeWidget(user: user),
              },
            ],
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context, ThemeData theme, AppUser user) {
    return AppBar(
      title: const MyTrainingsLogo(size: 30),
      actions: [
        // Push Notification trigger / test
        Consumer(
          builder: (context, ref, _) => IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () async {
              await ref.read(notificationServiceProvider).showInstantNotification(
                title: '🏋️ МоиТренировки',
                body: 'Добро пожаловать в «МоиТренировки»! Запланируйте вашу следующую тренировку.',
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Уведомление отправлено на устройство!')),
                );
              }
            },
          ),
        ),
        // QR scan (client) or QR show (trainer)
        if (user.role == UserRole.client)
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_outlined),
            onPressed: () => context.push('/qr-scanner'),
          ),
        if (user.role == UserRole.trainer)
          IconButton(
            icon: const Icon(Icons.qr_code_outlined),
            onPressed: () => context.push('/trainer/qr'),
          ),
      ],
    );
  }

  Widget _buildGreeting(BuildContext context, ThemeData theme, AppUser user) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'ДОБРОЕ УТРО'
        : hour < 17
            ? 'ДОБРЫЙ ДЕНЬ'
            : 'ДОБРЫЙ ВЕЧЕР';

    final firstName = user.name.split(' ').first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: theme.textTheme.labelSmall,
        ).animate().fadeIn(duration: 300.ms),
        Text(
          firstName.toUpperCase(),
          style: theme.textTheme.displayMedium,
        ).animate(delay: 100.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(color: theme.colorScheme.primary, width: 1.5),
          ),
          child: Text(
            user.role.label.toUpperCase(),
            style: theme.textTheme.labelSmall,
          ),
        ).animate(delay: 200.ms).fadeIn(),
      ],
    );
  }
}

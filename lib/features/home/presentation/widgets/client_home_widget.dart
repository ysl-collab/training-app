import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../shared/models/app_user.dart';
import '../../../../shared/models/booking.dart';
import '../../../../shared/services/booking_service.dart';
import '../../../../shared/services/pedometer_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/stock_photos.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../shared/services/club_service.dart';

class ClientHomeWidget extends ConsumerStatefulWidget {
  final AppUser user;

  const ClientHomeWidget({super.key, required this.user});

  @override
  ConsumerState<ClientHomeWidget> createState() => _ClientHomeWidgetState();
}

class _ClientHomeWidgetState extends ConsumerState<ClientHomeWidget> {
  int _selectedFilterIdx = 0;
  final List<String> _filters = ['Все', 'Тренировки', 'Клубы', 'Кроссфит', 'Бокс', 'Йога'];

  void _showMyQrPassDialog(BuildContext context, AppUser user) {
    final passData = 'trainbook://client/pass?uid=${user.uid}&name=${Uri.encodeComponent(user.name)}&ts=${DateTime.now().millisecondsSinceEpoch}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        decoration: BoxDecoration(
          color: Theme.of(ctx).brightness == Brightness.dark
              ? const Color(0xFF1C1C1E)
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              'ЭЛЕКТРОННЫЙ ПРОПУСК',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Поднесите к турникету клуба или покажите на ресепшене',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.appleSystemGray),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  QrImageView(
                    data: passData,
                    version: QrVersions.auto,
                    size: 200,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Colors.black,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user.name.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.black,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'КЛИЕНТСКИЙ АБОНЕМЕНТ · АКТИВЕН',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF636366),
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Share.share(
                        'Мой электронный пропуск в клуб «МоиТренировки»: $passData',
                        subject: 'Электронный пропуск — ${user.name}',
                      );
                    },
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('ПОДЕЛИТЬСЯ'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('ЗАКРЫТЬ'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final upcomingAsync = ref.watch(clientUpcomingBookingsProvider(widget.user.uid));
    final stepsAsync = ref.watch(pedometerProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── 1. Top Header Profile Bar (Apple Minimalist) ───────────────────
        _buildUserHeader(context, theme, widget.user),
        const SizedBox(height: 20),

        // ── 2. Pill Filter Tabs (Apple Segmented Capsule) ──────────────────
        _buildFilterChips(context, theme),
        const SizedBox(height: 20),

        // ── 3. Bento Grid Hub (Apple Squircle Monochrome) ──────────────────
        _buildBentoGrid(context, theme, stepsAsync),
        const SizedBox(height: 24),

        // ── 4. Daily Activity Rings Widget ─────────────────────────────────
        _buildDailyActivityRings(context, theme, stepsAsync),
        const SizedBox(height: 28),

        // ── 5. Featured Workouts 2-Column Grid with Stock Photos ───────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'ТРЕНИРОВКИ',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () => context.go('/catalog'),
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppTheme.appleSystemGray),
              label: const Text(
                'Все',
                style: TextStyle(
                  color: AppTheme.appleSystemGray,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _buildWorkoutsGrid(context, theme),
        const SizedBox(height: 28),

        // ── 5.1 Спортивные клубы и фитнес-центры ───────────────────────────
        _buildClubsSection(context, theme),
        const SizedBox(height: 28),

        // ── 6. Upcoming Scheduled Sessions ─────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'БЛИЖАЙШИЕ ЗАПИСИ',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            TextButton(
              onPressed: () => context.go('/bookings'),
              child: const Text('График →', style: TextStyle(color: AppTheme.appleSystemGray, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 12),

        upcomingAsync.when(
          data: (bookings) => bookings.isEmpty
              ? _EmptyBookingsCard(onTap: () => context.go('/catalog'))
              : Column(
                  children: bookings.take(3).map((b) => _UpcomingBookingCard(booking: b)).toList(),
                ),
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(color: Colors.white)),
          ),
          error: (e, _) => Text('Ошибка: $e'),
        ),

        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildUserHeader(BuildContext context, ThemeData theme, AppUser user) {
    final firstName = user.name.split(' ').first;

    return Row(
      children: [
        AppAvatar(
          photoUrl: user.photoUrl,
          name: user.name,
          radius: 24,
          onTap: () => context.go('/settings'),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Привет, $firstName',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Готов к тренировке?',
                style: TextStyle(
                  color: AppTheme.appleSystemGray,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        // Apple Wallet-style Pass button (Borderless)
        GestureDetector(
          onTap: () => _showMyQrPassDialog(context, user),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.black.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.qr_code_rounded,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  'ПРОПУСК',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildFilterChips(BuildContext context, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final isSelected = _selectedFilterIdx == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedFilterIdx = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isDark ? Colors.white : Colors.black)
                    : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  _filters[i],
                  style: TextStyle(
                    color: isSelected
                        ? (isDark ? Colors.black : Colors.white)
                        : theme.colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ).animate(delay: 100.ms).fadeIn();
  }

  Widget _buildBentoGrid(BuildContext context, ThemeData theme, AsyncValue<StepData> stepsAsync) {
    final stepsCount = stepsAsync.value?.steps ?? 11000;
    final calories = stepsAsync.value?.calories ?? 440;
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        // ── Bento Card 1: Apple Translucent Hero Card (No Border) ─────────────
        GestureDetector(
          onTap: () => context.go('/catalog'),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: AppTheme.glassBoxDecoration(context: context, radius: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Программы\nи тренеры',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                        letterSpacing: -0.5,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Персональный подбор →',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white : Colors.black,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.north_east_rounded, color: isDark ? Colors.black : Colors.white, size: 18),
                ),
              ],
            ),
          ),
        ).animate(delay: 150.ms).fadeIn().scale(begin: const Offset(0.98, 0.98), end: const Offset(1, 1)),


        const SizedBox(height: 12),

        // ── Bento Row 2: Dual Split (Steps & Personal QR Pass) ─────────────
        Row(
          children: [
            // Left: Steps Today
            Expanded(
              child: GestureDetector(
                onTap: () => context.go('/health'),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Шагов сегодня',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        NumberFormat('#,###').format(stepsCount),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                          letterSpacing: -0.5,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.local_fire_department_rounded, color: theme.colorScheme.primary, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            '$calories ккал',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Right: Apple White Electronic Turnstile Pass
            Expanded(
              child: GestureDetector(
                onTap: () => _showMyQrPassDialog(context, widget.user),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'QR-пропуск',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white70 : const Color(0xFF636366),
                            ),
                          ),
                          Icon(Icons.qr_code_2_rounded, size: 22, color: theme.colorScheme.onSurface),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Вход в клуб',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                          letterSpacing: -0.5,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Показать на турникете →',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ).animate(delay: 200.ms).fadeIn(),

        const SizedBox(height: 12),

        // ── Bento Card 3: Camera QR Scanner Card ───────────────────────────
        GestureDetector(
          onTap: () => context.push('/qr-scanner'),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.qr_code_scanner_rounded, color: theme.colorScheme.onSurface, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'СКАНЕР QR-КОДА',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Сканировать тренера или оборудование',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.textTheme.bodySmall?.color,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.06),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.arrow_forward_ios_rounded, color: theme.colorScheme.onSurface, size: 14),
                ),
              ],
            ),
          ),
        ).animate(delay: 250.ms).fadeIn(),
      ],
    );
  }

  Widget _buildDailyActivityRings(BuildContext context, ThemeData theme, AsyncValue<StepData> stepsAsync) {
    final steps = stepsAsync.value?.steps ?? 11000;
    final calories = stepsAsync.value?.calories ?? 440;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 24),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'АКТИВНОСТЬ',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => context.go('/health'),
                      child: Text(
                        'Подробнее →',
                        style: TextStyle(
                          color: theme.textTheme.bodySmall?.color,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _ActivityMetricRow(
                  label: 'Шаги',
                  value: NumberFormat('#,###').format(steps),
                  target: '16 000',
                  color: isDark ? Colors.white : Colors.black,
                ),
                const SizedBox(height: 10),
                _ActivityMetricRow(
                  label: 'Калории',
                  value: '$calories',
                  target: '680 ккал',
                  color: isDark ? const Color(0xFFD1D1D6) : const Color(0xFF636366),
                ),
                const SizedBox(height: 10),
                _ActivityMetricRow(
                  label: 'Вода',
                  value: '1.8',
                  target: '2.5 л',
                  color: const Color(0xFF8E8E93),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          // Clean Activity Rings Stack
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: (steps / 16000).clamp(0.0, 1.0),
                  strokeWidth: 7,
                  backgroundColor: isDark ? Colors.white12 : Colors.black12,
                  color: isDark ? Colors.white : Colors.black,
                ),
                SizedBox(
                  width: 62,
                  height: 62,
                  child: CircularProgressIndicator(
                    value: (calories / 680).clamp(0.0, 1.0),
                    strokeWidth: 6,
                    backgroundColor: isDark ? Colors.white12 : Colors.black12,
                    color: isDark ? const Color(0xFFD1D1D6) : const Color(0xFF636366),
                  ),
                ),
                SizedBox(
                  width: 42,
                  height: 42,
                  child: CircularProgressIndicator(
                    value: (1.8 / 2.5).clamp(0.0, 1.0),
                    strokeWidth: 5,
                    backgroundColor: isDark ? Colors.white12 : Colors.black12,
                    color: const Color(0xFF8E8E93),
                  ),
                ),
                Icon(Icons.bolt_rounded, color: theme.colorScheme.onSurface, size: 16),
              ],
            ),
          ),
        ],
      ),
    ).animate(delay: 300.ms).fadeIn();
  }


  Widget _buildWorkoutsGrid(BuildContext context, ThemeData theme) {
    final workouts = StockPhotos.featuredWorkouts;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: workouts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.76,
      ),
      itemBuilder: (context, idx) {
        final w = workouts[idx];
        return _WorkoutCard(workout: w);
      },
    ).animate(delay: 350.ms).fadeIn();
  }

  Widget _buildClubsSection(BuildContext context, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    final clubsAsync = ref.watch(clubsByCityProvider(''));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 18,
                  decoration: BoxDecoration(
                    color: AppTheme.voltLime,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'КЛУБЫ И СПОРТЗАЛЫ',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: () => context.go('/catalog'),
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppTheme.appleSystemGray),
              label: const Text(
                'Все залы',
                style: TextStyle(
                  color: AppTheme.appleSystemGray,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        clubsAsync.when(
          data: (clubs) {
            if (clubs.isEmpty) {
              return GestureDetector(
                onTap: () => context.go('/catalog'),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.voltLime.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.fitness_center_rounded, color: AppTheme.voltLime, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Записаться в фитнес-клуб',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Выберите клуб и оформите визит онлайн',
                              style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              );
            }

            return SizedBox(
              height: 155,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: clubs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (ctx, i) {
                  final c = clubs[i];
                  return GestureDetector(
                    onTap: () => context.push('/catalog/club/${c.id}'),
                    child: Container(
                      width: 220,
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.voltLime.withValues(alpha: isDark ? 0.2 : 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${c.sport.emoji} ${c.sport.label}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: isDark ? AppTheme.voltLime : const Color(0xFF15803D),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                              const SizedBox(width: 2),
                              Text(
                                c.rating > 0 ? c.rating.toStringAsFixed(1) : '4.9',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            c.address ?? c.city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'ЗАПИСАТЬСЯ →',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
          loading: () => const SizedBox(
            height: 80,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    ).animate(delay: 320.ms).fadeIn();
  }
}

class _ActivityMetricRow extends StatelessWidget {
  final String label;
  final String value;
  final String target;
  final Color color;

  const _ActivityMetricRow({
    required this.label,
    required this.value,
    required this.target,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 12, color: AppTheme.appleSystemGray, fontWeight: FontWeight.w500),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w700),
        ),
        Text(
          ' / $target',
          style: const TextStyle(fontSize: 11, color: Color(0xFF636366), fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class _WorkoutCard extends StatelessWidget {
  final Map<String, dynamic> workout;

  const _WorkoutCard({required this.workout});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => context.go('/catalog'),
      child: Container(
        decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    workout['image'] as String,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: Colors.grey.shade900),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, isDark ? const Color(0xFF1C1C1E) : Colors.white],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.bookmark_outline_rounded, color: Colors.white, size: 16),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      workout['title'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                        height: 1.2,
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.timer_outlined, size: 12, color: theme.textTheme.bodySmall?.color),
                            const SizedBox(width: 4),
                            Text(
                              workout['duration'] as String,
                              style: TextStyle(fontSize: 10, color: theme.textTheme.bodySmall?.color, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            workout['level'] as String,
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingBookingCard extends StatelessWidget {
  final Booking booking;

  const _UpcomingBookingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isDark ? Colors.white : Colors.black,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('d').format(booking.date),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.black : Colors.white,
                  ),
                ),
                Text(
                  DateFormat('MMM', 'ru').format(booking.date).toUpperCase(),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.black87 : Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.trainerName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 12, color: theme.textTheme.bodySmall?.color),
                    const SizedBox(width: 4),
                    Text(
                      booking.timeSlot,
                      style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  booking.clubName,
                  style: TextStyle(color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7), fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${booking.price.toInt()} ₽',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyBookingsCard extends StatelessWidget {
  final VoidCallback onTap;

  const _EmptyBookingsCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.fitness_center_rounded, color: theme.colorScheme.onSurface, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Нет активных записей',
                    style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Выбрать персонального тренера →',
                    style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: theme.colorScheme.outline),
          ],
        ),
      ),
    );
  }
}


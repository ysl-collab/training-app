import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/services/booking_service.dart';
import '../../../../shared/models/app_user.dart';
import '../../../../shared/models/booking.dart';

class TrainerHomeWidget extends ConsumerStatefulWidget {
  final AppUser user;

  const TrainerHomeWidget({super.key, required this.user});

  @override
  ConsumerState<TrainerHomeWidget> createState() => _TrainerHomeWidgetState();
}

class _TrainerHomeWidgetState extends ConsumerState<TrainerHomeWidget> {
  DateTime _selectedDay = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bookingsAsync = ref.watch(
      trainerBookingsForDayProvider((widget.user.uid, _selectedDay)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Quick stats
        _buildStats(context, theme),
        const SizedBox(height: 20),

        // Quick actions
        _buildQuickActions(context, theme),
        const SizedBox(height: 24),

        // Today's schedule header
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
            Expanded(
              child: Text(
                'РАСПИСАНИЕ',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            TextButton(
              onPressed: () => context.push('/trainer/schedule'),
              child: const Text('Настроить →', style: TextStyle(color: AppTheme.appleSystemGray, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Mini calendar strip
        _buildDayStrip(context, theme),
        const SizedBox(height: 16),

        // Bookings for selected day
        bookingsAsync.when(
          data: (bookings) => bookings.isEmpty
              ? _EmptyDay(date: _selectedDay)
              : Column(
                  children: bookings
                      .map((b) => _BookingTile(booking: b))
                      .toList(),
                ),
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          ),
          error: (e, _) => _EmptyDay(date: _selectedDay),
        ),

        const SizedBox(height: 20),

        // Attendance action
        Container(
          padding: const EdgeInsets.all(18),
          decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.how_to_reg_outlined, size: 22, color: isDark ? Colors.white : Colors.black),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ПОСЕЩАЕМОСТЬ',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Отметьте клиентов на тренировке',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.textTheme.bodySmall?.color,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () => context.push('/trainer/attendance'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('ОТКРЫТЬ'),
              ),
            ],
          ),
        ).animate(delay: 300.ms).fadeIn(),

      ],
    );
  }

  Widget _buildStats(BuildContext context, ThemeData theme) {
    return const Row(
      children: [
        Expanded(
          child: _StatBox(
            value: '12',
            label: 'КЛИЕНТОВ\nСЕГОДНЯ',
            icon: Icons.people_outline,
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _StatBox(
            value: '85%',
            label: 'ПОСЕЩ.\nНЕДЕЛЯ',
            icon: Icons.check_circle_outline,
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: _StatBox(
            value: '4.8',
            label: 'РЕЙТИНГ',
            icon: Icons.star_outline,
          ),
        ),
      ],
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildQuickActions(BuildContext context, ThemeData theme) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _ActionChip(
            icon: Icons.qr_code_rounded,
            label: 'МОЙ QR-КОД',
            onTap: () => context.push('/trainer/qr'),
            isPrimary: true,
          ),
          const SizedBox(width: 8),
          _ActionChip(
            icon: Icons.payments_outlined,
            label: 'ПРАЙС-ЛИСТ',
            onTap: () => context.push('/trainer/pricelist'),
          ),
          const SizedBox(width: 8),
          _ActionChip(
            icon: Icons.history_rounded,
            label: 'ИСТОРИЯ',
            onTap: () => context.push('/bookings'),
          ),
          const SizedBox(width: 8),
          _ActionChip(
            icon: Icons.calendar_month_outlined,
            label: 'ГРАФИК',
            onTap: () => context.push('/trainer/schedule'),
          ),
        ],
      ),
    ).animate(delay: 150.ms).fadeIn();
  }

  Widget _buildDayStrip(BuildContext context, ThemeData theme) {
    final now = DateTime.now();
    final days = List.generate(7, (i) => now.add(Duration(days: i - 1)));

    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final day = days[i];
          final isSelected = isSameDay(day, _selectedDay);
          final isToday = isSameDay(day, now);

          return GestureDetector(
            onTap: () => setState(() => _selectedDay = day),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 50,
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : AppTheme.appleDarkSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? Colors.white
                      : (isToday ? Colors.white54 : AppTheme.appleDarkBorder),
                  width: 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _formatWeekday(day),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? Colors.black : AppTheme.appleSystemGray,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    day.day.toString(),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? Colors.black : Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatWeekday(DateTime day) {
    try {
      final str = DateFormat('EE', 'ru').format(day).toUpperCase();
      return str.length >= 2 ? str.substring(0, 2) : str;
    } catch (_) {
      const names = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];
      return names[(day.weekday - 1) % 7];
    }
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;

  const _StatBox({required this.value, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.outline),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: theme.textTheme.bodySmall?.color,
              letterSpacing: 0.5,
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bg = isPrimary
        ? (isDark ? Colors.white : Colors.black)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05));
    final fg = isPrimary
        ? (isDark ? Colors.black : Colors.white)
        : theme.colorScheme.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fg,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingTile extends StatelessWidget {
  final Booking booking;

  const _BookingTile({required this.booking});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => context.push('/bookings'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.glassBoxDecoration(context: context, radius: 18),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 36,
              decoration: BoxDecoration(
                color: booking.attended
                    ? (isDark ? Colors.white : Colors.black)
                    : theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.clientName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${booking.priceItemName} · ${booking.timeSlot}',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${booking.price.toInt()} ₽',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, size: 18, color: theme.colorScheme.outline),
          ],
        ),
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  final DateTime date;

  const _EmptyDay({required this.date});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    String formatted;
    try {
      formatted = DateFormat('d MMMM', 'ru').format(date);
    } catch (_) {
      formatted = '${date.day}.${date.month}';
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
      child: Center(
        child: Text(
          'Нет записей на $formatted',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.outline,
          ),
        ),
      ),
    );
  }
}


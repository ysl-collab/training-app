import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../shared/services/user_service.dart';
import '../../../../shared/services/booking_service.dart';
import '../../../../shared/models/booking.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../../../core/constants/enums.dart';

class TrainerAttendanceScreen extends ConsumerStatefulWidget {
  const TrainerAttendanceScreen({super.key});

  @override
  ConsumerState<TrainerAttendanceScreen> createState() =>
      _TrainerAttendanceScreenState();
}

class _TrainerAttendanceScreenState
    extends ConsumerState<TrainerAttendanceScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final userAsync = ref.watch(currentAppUserProvider);

    return userAsync.when(
      data: (user) {
        if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

        final bookingsAsync = ref.watch(
          trainerBookingsForDayProvider((user.uid, _selectedDate)),
        );

        return Scaffold(
          appBar: AppBar(
            title: const Text('ПОСЕЩАЕМОСТЬ'),
          ),
          body: Column(
            children: [
              // Date picker bar
              _buildDateBar(theme),

              // Bookings
              Expanded(
                child: bookingsAsync.when(
                  data: (bookings) => bookings.isEmpty
                      ? _EmptyDay(date: _selectedDate)
                      : ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: bookings.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (ctx, i) => _AttendanceTile(
                            booking: bookings[i],
                            onMark: (attended, comment) =>
                                _markAttendance(bookings[i], attended, comment),
                          ).animate(delay: Duration(milliseconds: i * 60))
                              .fadeIn()
                              .slideY(begin: 0.05, end: 0),
                        ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => _EmptyDay(date: _selectedDate),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
    );
  }

  Widget _buildDateBar(ThemeData theme) {
    final now = DateTime.now();
    final days = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));

    return Container(
      height: 80,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.dividerColor, width: 1)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final day = days[i];
          final isSelected = isSameDay(day, _selectedDate);
          final isToday = isSameDay(day, now);

          return GestureDetector(
            onTap: () => setState(() => _selectedDate = day),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 52,
              decoration: BoxDecoration(
                color: isSelected ? theme.colorScheme.primary : Colors.transparent,
                border: Border.all(
                  color: isToday ? const Color(0xFFFF3B00) : theme.colorScheme.primary,
                  width: isToday ? 2.5 : 1.5,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _formatWeekday(day),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? theme.colorScheme.onPrimary : null,
                    ),
                  ),
                  Text(
                    day.day.toString(),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? theme.colorScheme.onPrimary : null,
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

  Future<void> _markAttendance(Booking booking, bool attended, String? comment) async {
    try {
      await ref.read(bookingServiceProvider).markAttendance(
            bookingId: booking.id,
            attended: attended,
            comment: comment,
          );

      if (mounted) {
        BrutalistSnackbar.show(
          context,
          attended ? '✓ ${booking.clientName} отмечен' : '✗ ${booking.clientName} — не пришёл',
          isSuccess: attended,
          isError: !attended,
        );
      }
    } catch (e) {
      if (mounted) {
        BrutalistSnackbar.show(context, 'Ошибка: $e', isError: true);
      }
    }
  }
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// ─── Attendance tile ────────────────────────────────────────────────────────
class _AttendanceTile extends StatelessWidget {
  final Booking booking;
  final Future<void> Function(bool attended, String? comment) onMark;

  const _AttendanceTile({required this.booking, required this.onMark});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCompleted = booking.status == BookingStatus.completed ||
        booking.status == BookingStatus.noShow;

    Color statusColor;
    if (booking.attended) {
      statusColor = const Color(0xFF00FF41);
    } else if (booking.status == BookingStatus.noShow) {
      statusColor = const Color(0xFFFF3B00);
    } else {
      statusColor = theme.dividerColor;
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.primary, width: 2),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Status indicator
                Container(
                  width: 4,
                  height: 52,
                  color: statusColor,
                ),
                const SizedBox(width: 12),

                // Avatar placeholder
                Container(
                  width: 44,
                  height: 44,
                  color: theme.colorScheme.surface,
                  child: Center(
                    child: Text(
                      booking.clientName.isNotEmpty
                          ? booking.clientName[0].toUpperCase()
                          : '?',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(booking.clientName, style: theme.textTheme.titleSmall),
                      Text(booking.timeSlot, style: theme.textTheme.bodySmall),
                      Text(booking.priceItemName, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),

                Text(
                  '${booking.price.toInt()} ₽',
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
          ),

          // Trainer comment if exists
          if (booking.trainerComment != null) ...[
            const Divider(height: 0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.comment_outlined, size: 14),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      booking.trainerComment!,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Action buttons (only if not yet completed)
          if (!isCompleted) ...[
            const Divider(height: 0),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showCommentDialog(context, false),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('НЕ ПРИШЁЛ'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFF3B00),
                        side: const BorderSide(color: Color(0xFFFF3B00), width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showCommentDialog(context, true),
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('ПРИШЁЛ'),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Status badge
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8),
              color: statusColor.withOpacity(0.1),
              child: Center(
                child: Text(
                  booking.attended ? '✓ ПОСЕТИЛ' : '✗ НЕ ЯВИЛСЯ',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showCommentDialog(BuildContext context, bool attended) {
    final commentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(attended ? 'КЛИЕНТ ПРИШЁЛ' : 'КЛИЕНТ НЕ ПРИШЁЛ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${booking.clientName}', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 16),
            TextField(
              controller: commentCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'КОММЕНТАРИЙ (НЕОБЯЗАТЕЛЬНО)',
                hintText: 'Например: отработал спину, хорошая техника...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ОТМЕНА'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onMark(attended, commentCtrl.text.trim().isEmpty ? null : commentCtrl.text.trim());
            },
            child: const Text('ПОДТВЕРДИТЬ'),
          ),
        ],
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

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📋', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(
            'Нет записей на $formatted',
            style: theme.textTheme.headlineSmall,
          ),
        ],
      ),
    );
  }
}

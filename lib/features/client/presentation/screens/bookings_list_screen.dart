import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/services/booking_service.dart';
import '../../../../shared/services/user_service.dart';
import '../../../../shared/services/wallet_service.dart';
import '../../../../shared/models/booking.dart';
import '../../../../shared/models/app_user.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_theme.dart';

class BookingsListScreen extends ConsumerStatefulWidget {
  const BookingsListScreen({super.key});

  @override
  ConsumerState<BookingsListScreen> createState() => _BookingsListScreenState();
}

class _BookingsListScreenState extends ConsumerState<BookingsListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentAppUserProvider);

    return userAsync.when(
      data: (user) {
        if (user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final isTrainer = user.role == UserRole.trainer;
        final bookingsAsync = ref.watch(bookingsForUserProvider(user));

        return Scaffold(
          appBar: AppBar(
            title: Text(
              isTrainer ? 'ЖУРНАЛ КЛИЕНТОВ' : 'МОИ ТРЕНИРОВКИ',
              style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.2),
            ),
            actions: [
              if (isTrainer)
                IconButton(
                  tooltip: 'Сканировать QR клиента',
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  onPressed: () => context.push('/qr-scanner'),
                ),
            ],
            bottom: TabBar(
              controller: _tabCtrl,
              labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5),
              indicatorWeight: 3,
              tabs: isTrainer
                  ? const [
                      Tab(text: 'СЕГОДНЯ & ПЛАН'),
                      Tab(text: 'ПРОВЕДЁННЫЕ'),
                      Tab(text: 'ОТМЕНЫ / НЕЯВКИ'),
                    ]
                  : const [
                      Tab(text: 'ПРЕДСТОЯЩИЕ'),
                      Tab(text: 'ЗАВЕРШЁННЫЕ'),
                      Tab(text: 'ИСТОРИЯ'),
                    ],
            ),
          ),
          body: bookingsAsync.when(
            data: (bookings) {
              if (isTrainer) {
                return _buildTrainerBody(context, user, bookings);
              } else {
                return _buildClientBody(context, user, bookings);
              }
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 48, color: Colors.redAccent),
                    const SizedBox(height: 12),
                    Text('Ошибка загрузки записей: $e', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => ref.invalidate(bookingsForUserProvider(user)),
                      child: const Text('ПОВТОРИТЬ'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
    );
  }

  // ─── Trainer Interface ─────────────────────────────────────────────────────
  Widget _buildTrainerBody(BuildContext context, AppUser trainer, List<Booking> bookings) {
    final now = DateTime.now();
    final todayBookings = bookings.where((b) {
      return b.date.year == now.year && b.date.month == now.month && b.date.day == now.day;
    }).toList();

    final upcoming = bookings.where((b) =>
      b.status == BookingStatus.pending || b.status == BookingStatus.confirmed
    ).toList();

    final completed = bookings.where((b) =>
      b.status == BookingStatus.completed
    ).toList();

    final history = bookings.where((b) =>
      b.status == BookingStatus.cancelled || b.status == BookingStatus.noShow
    ).toList();

    final totalRevenue = bookings
        .where((b) => b.status == BookingStatus.completed || b.isPaid)
        .fold<double>(0.0, (sum, b) => sum + b.price);

    return Column(
      children: [
        // Trainer Stats & Quick Actions Strip
        _TrainerHeaderStats(
          upcomingCount: upcoming.length,
          todayCount: todayBookings.length,
          totalRevenue: totalRevenue,
          onScanQr: () => context.push('/qr-scanner'),
          onShowMyQr: () => context.push('/trainer/qr'),
          onOpenSchedule: () => context.push('/trainer/schedule'),
        ),

        // Tabs Content
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              // Tab 1: Today & Upcoming clients
              _TrainerBookingsList(
                bookings: upcoming,
                emptyText: 'Нет предстоящих записей',
                emptySubtext: 'Клиенты пока не записались на ближайшие слоты. Поделитесь QR-кодом для записи!',
                emptyActionLabel: 'ПОКАЗАТЬ МОЙ QR-КОД',
                onEmptyAction: () => context.push('/trainer/qr'),
                onMarkAttendance: (b, attended) => _markAttendance(b, attended),
                onAddNote: (b) => _showTrainerNoteDialog(b),
              ),

              // Tab 2: Completed Workouts
              _TrainerBookingsList(
                bookings: completed,
                emptyText: 'Нет проведённых тренировок',
                emptySubtext: 'Здесь будут отображаться тренировки, на которых вы отметили визит клиентов.',
                onMarkAttendance: null,
                onAddNote: (b) => _showTrainerNoteDialog(b),
              ),

              // Tab 3: Cancellations and No-shows
              _TrainerBookingsList(
                bookings: history,
                emptyText: 'Список чист',
                emptySubtext: 'Отменённые записи и неявки будут фиксироваться в этом разделе.',
                onMarkAttendance: null,
                onAddNote: (b) => _showTrainerNoteDialog(b),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Client Interface ──────────────────────────────────────────────────────
  Widget _buildClientBody(BuildContext context, AppUser client, List<Booking> bookings) {
    final upcoming = bookings.where((b) =>
      b.status == BookingStatus.pending || b.status == BookingStatus.confirmed
    ).toList();

    final completed = bookings.where((b) =>
      b.status == BookingStatus.completed
    ).toList();

    final history = bookings.where((b) =>
      b.status == BookingStatus.cancelled || b.status == BookingStatus.noShow
    ).toList();

    return TabBarView(
      controller: _tabCtrl,
      children: [
        // Tab 1: Client Upcoming
        _ClientBookingsList(
          bookings: upcoming,
          emptyText: 'Нет предстоящих тренировок',
          emptySubtext: 'Выберите персонального тренера или клуб в каталоге для записи на занятие.',
          emptyActionLabel: 'НАЙТИ ТРЕНЕРА',
          onEmptyAction: () => context.go('/catalog'),
          onCancel: (b) => _cancelBooking(b),
          onShowTicket: (b) => _showQrTicket(b),
          onReview: null,
        ),

        // Tab 2: Client Completed
        _ClientBookingsList(
          bookings: completed,
          emptyText: 'Нет завершённых тренировок',
          emptySubtext: 'После того как тренер отметит ваш визит, тренировка появится здесь.',
          onCancel: null,
          onShowTicket: null,
          onReview: (b) => _showReviewDialog(b),
        ),

        // Tab 3: Client History (Cancelled/No-show)
        _ClientBookingsList(
          bookings: history,
          emptyText: 'История пуста',
          emptySubtext: 'В этом разделе хранятся отменённые записи.',
          onCancel: null,
          onShowTicket: null,
          onReview: null,
        ),
      ],
    );
  }

  // ─── Trainer Actions ───────────────────────────────────────────────────────
  Future<void> _markAttendance(Booking booking, bool attended) async {
    final actionText = attended ? 'ОТМЕТИТЬ ПОСЕЩЕНИЕ' : 'ОТМЕТИТЬ НЕЯВКУ';
    final descText = attended
        ? 'Отметить, что ${booking.clientName} успешно посетил(а) тренировку?'
        : 'Отметить, что ${booking.clientName} не явился(ась) на тренировку?';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(actionText),
        content: Text(descText),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ОТМЕНА')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: attended ? const Color(0xFF10B981) : const Color(0xFFFF3B30),
            ),
            child: Text(attended ? 'ОТМЕТИТЬ' : 'НЕ ЯВИЛСЯ'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(bookingServiceProvider).markAttendance(
        bookingId: booking.id,
        attended: attended,
      );

      final user = ref.read(currentAppUserProvider).value;
      if (user != null) {
        ref.invalidate(bookingsForUserProvider(user));
        ref.invalidate(trainerAllBookingsStreamProvider(user.uid));
        ref.invalidate(trainerBookingsForDayProvider((user.uid, booking.date)));
      }

      if (mounted) {
        BrutalistSnackbar.show(
          context,
          attended
              ? '✓ Клиент ${booking.clientName} успешно отмечен(а)!'
              : '✗ Клиент ${booking.clientName} помечен как неявившийся',
          isSuccess: attended,
          isError: !attended,
        );
      }
    }
  }

  void _showTrainerNoteDialog(Booking booking) {
    final noteCtrl = TextEditingController(text: booking.trainerComment ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          left: 20,
          right: 20,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFF38383A),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(Icons.edit_note_rounded, color: Colors.white, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'ЗАМЕТКА ТРЕНЕРА · ${booking.clientName.toUpperCase()}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Тренировка: ${booking.priceItemName} · ${DateFormat('d MMMM, HH:mm', 'ru').format(booking.date)}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: noteCtrl,
              maxLines: 4,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF2C2C2E),
                hintText: 'Зафиксируйте рабочие веса, рекомендации по питанию, технику или самочувствие клиента...',
                hintStyle: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 20),
            BrutalistButton(
              label: 'СОХРАНИТЬ ЗАМЕТКУ',
              onPressed: () async {
                Navigator.pop(ctx);
                await ref.read(bookingServiceProvider).addTrainerComment(
                  bookingId: booking.id,
                  comment: noteCtrl.text.trim(),
                );

                final user = ref.read(currentAppUserProvider).value;
                if (user != null) {
                  ref.invalidate(bookingsForUserProvider(user));
                }

                if (mounted) {
                  BrutalistSnackbar.show(context, 'Заметка сохранена!', isSuccess: true);
                }
              },
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  // ─── Client Actions ────────────────────────────────────────────────────────
  Future<void> _cancelBooking(Booking booking) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ОТМЕНИТЬ ЗАПИСЬ?'),
        content: Text(
          'Тренировка: ${booking.timeSlot}, ${DateFormat('d MMMM', 'ru').format(booking.date)}\n\n'
          'Средства (${booking.price.toInt()} ₽) будут мгновенно возвращены на ваш баланс кошелька.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('НЕТ')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF3B00)),
            child: const Text('ОТМЕНИТЬ'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(bookingServiceProvider).cancelBooking(booking.id);
      if (booking.isPaid) {
        await ref.read(walletProvider.notifier).refund(
          booking.price,
          'Возврат за отмену тренировки: ${booking.trainerName}',
          bookingId: booking.id,
        );
      }

      final user = ref.read(currentAppUserProvider).value;
      if (user != null) {
        ref.invalidate(bookingsForUserProvider(user));
        ref.invalidate(clientBookingsStreamProvider(user.uid));
        ref.invalidate(clientUpcomingBookingsProvider(user.uid));
      }

      if (mounted) {
        BrutalistSnackbar.show(
          context,
          'Запись отменена. ${booking.price.toInt()} ₽ возвращены на кошелёк!',
          isSuccess: true,
        );
      }
    }
  }

  void _showQrTicket(Booking booking) {
    final qrData = 'trainbook://ticket?id=${booking.id}&client=${booking.clientId}&time=${booking.timeSlot}';

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF10141E),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: AppTheme.voltLime, width: 2),
            boxShadow: [
              BoxShadow(
                color: AppTheme.voltLime.withValues(alpha: 0.3),
                blurRadius: 24,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.confirmation_number_outlined, color: AppTheme.voltLime, size: 22),
                      SizedBox(width: 8),
                      Text('ЭЛЕКТРОННЫЙ БИЛЕТ', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1)),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 200,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                booking.trainerName.toUpperCase(),
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(
                '${DateFormat('d MMMM yyyy', 'ru').format(booking.date)} • ${booking.timeSlot}',
                style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.voltLime.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  booking.isPaid ? 'ОПЛАЧЕНО: ${booking.price.toInt()} ₽' : 'ОПЛАТА В КЛУБЕ: ${booking.price.toInt()} ₽',
                  style: const TextStyle(color: AppTheme.voltLime, fontWeight: FontWeight.w900, fontSize: 11),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Покажите этот QR-код тренеру или на ресепшене клуба для быстрой отметки визита.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B), fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReviewDialog(Booking booking) {
    if (booking.reviewSubmitted) {
      BrutalistSnackbar.show(context, 'Отзыв уже оставлен');
      return;
    }
    if (booking.status != BookingStatus.completed) {
      BrutalistSnackbar.show(context, 'Можно оценить только завершённую тренировку');
      return;
    }

    int stars = 5;
    final reviewCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ОЦЕНИТЬ ТРЕНИРОВКУ', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Text('Тренер: ${booking.trainerName}', style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 24),

                // Stars
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) => GestureDetector(
                    onTap: () => setLocalState(() => stars = i + 1),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        i < stars ? Icons.star : Icons.star_outline,
                        size: 40,
                        color: i < stars ? const Color(0xFFFFE500) : Theme.of(context).dividerColor,
                      ),
                    ),
                  )),
                ),

                const SizedBox(height: 16),

                TextField(
                  controller: reviewCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'ОТЗЫВ',
                    hintText: 'Расскажите о тренировке...',
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await ref.read(bookingServiceProvider).submitReview(
                        bookingId: booking.id,
                        stars: stars,
                        text: reviewCtrl.text.trim(),
                      );

                      final user = ref.read(currentAppUserProvider).value;
                      if (user != null) {
                        ref.invalidate(bookingsForUserProvider(user));
                      }

                      if (mounted) BrutalistSnackbar.show(context, 'Отзыв отправлен!', isSuccess: true);
                    },
                    child: const Text('ОТПРАВИТЬ ОТЗЫВ'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Trainer Header Stats ──────────────────────────────────────────────────
class _TrainerHeaderStats extends StatelessWidget {
  final int upcomingCount;
  final int todayCount;
  final double totalRevenue;
  final VoidCallback onScanQr;
  final VoidCallback onShowMyQr;
  final VoidCallback onOpenSchedule;

  const _TrainerHeaderStats({
    required this.upcomingCount,
    required this.todayCount,
    required this.totalRevenue,
    required this.onScanQr,
    required this.onShowMyQr,
    required this.onOpenSchedule,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 24),
      child: Column(
        children: [
          Row(
            children: [
              _MetricItem(label: 'СЕГОДНЯ', value: '$todayCount', icon: Icons.bolt_rounded),
              Container(width: 1, height: 36, color: Colors.white12),
              _MetricItem(label: 'АКТИВНЫХ', value: '$upcomingCount', icon: Icons.people_alt_outlined),
              Container(width: 1, height: 36, color: Colors.white12),
              _MetricItem(label: 'В КАССЕ', value: '${totalRevenue.toInt()} ₽', icon: Icons.wallet_rounded),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.qr_code_scanner_rounded,
                  label: 'СКАН БИЛЕТА',
                  isPrimary: true,
                  onTap: onScanQr,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.qr_code_rounded,
                  label: 'МОЙ QR-КОД',
                  onTap: onShowMyQr,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _QuickActionButton(
                  icon: Icons.calendar_month_outlined,
                  label: 'ГРАФИК',
                  onTap: onOpenSchedule,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricItem({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: theme.colorScheme.outline),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.outline,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isPrimary
        ? (isDark ? Colors.white : Colors.black)
        : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05));
    final fg = isPrimary
        ? (isDark ? Colors.black : Colors.white)
        : Theme.of(context).colorScheme.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: fg, letterSpacing: 0.2),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Trainer Bookings List ──────────────────────────────────────────────────
class _TrainerBookingsList extends StatelessWidget {
  final List<Booking> bookings;
  final String emptyText;
  final String emptySubtext;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;
  final void Function(Booking, bool)? onMarkAttendance;
  final void Function(Booking)? onAddNote;

  const _TrainerBookingsList({
    required this.bookings,
    required this.emptyText,
    required this.emptySubtext,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.onMarkAttendance,
    this.onAddNote,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('📋', style: TextStyle(fontSize: 54)),
              const SizedBox(height: 16),
              Text(
                emptyText,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                emptySubtext,
                style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 13, height: 1.4),
                textAlign: TextAlign.center,
              ),
              if (emptyActionLabel != null && onEmptyAction != null) ...[
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: onEmptyAction,
                  child: Text(emptyActionLabel!),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (ctx, i) => _TrainerBookingCard(
        booking: bookings[i],
        onMarkAttendance: onMarkAttendance,
        onAddNote: onAddNote,
      ).animate(delay: Duration(milliseconds: i * 50)).fadeIn(),
    );
  }
}

class _TrainerBookingCard extends StatelessWidget {
  final Booking booking;
  final void Function(Booking, bool)? onMarkAttendance;
  final void Function(Booking)? onAddNote;

  const _TrainerBookingCard({
    required this.booking,
    this.onMarkAttendance,
    this.onAddNote,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isPendingOrConfirmed = booking.status == BookingStatus.pending || booking.status == BookingStatus.confirmed;

    return Container(
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Client Avatar with initials
                CircleAvatar(
                  radius: 24,
                  backgroundColor: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.08),
                  child: Text(
                    booking.clientName.isNotEmpty ? booking.clientName[0].toUpperCase() : 'К',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Client & Workout info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.clientName,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${booking.priceItemName} · ${booking.durationMinutes} мин',
                        style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded, size: 13, color: theme.colorScheme.outline),
                          const SizedBox(width: 4),
                          Text(
                            '${DateFormat('d MMMM', 'ru').format(booking.date)} • ${booking.timeSlot}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Price and payment badge
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${booking.price.toInt()} ₽',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    _StatusBadge(status: booking.status),
                  ],
                ),
              ],
            ),
          ),

          // Trainer note if available
          if (booking.trainerComment != null && booking.trainerComment!.isNotEmpty) ...[
            const Divider(height: 0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.sticky_note_2_outlined, size: 16, color: Colors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Заметка: ${booking.trainerComment}',
                      style: const TextStyle(fontSize: 12, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Client review if available
          if (booking.reviewSubmitted && booking.reviewStars != null) ...[
            const Divider(height: 0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  ...List.generate(5, (i) => Icon(
                    i < booking.reviewStars! ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 16,
                    color: Colors.amber,
                  )),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      booking.reviewText?.isNotEmpty == true ? '«${booking.reviewText}»' : 'Оценка клиента',
                      style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Trainer action buttons
          const Divider(height: 0),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (isPendingOrConfirmed && onMarkAttendance != null) ...[
                  Expanded(
                    flex: 3,
                    child: ElevatedButton.icon(
                      onPressed: () => onMarkAttendance!(booking, true),
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                      label: const Text('ОТМЕТИТЬ ВИЗИТ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: () => onMarkAttendance!(booking, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFFF3B30),
                        backgroundColor: const Color(0xFFFF3B30).withValues(alpha: 0.08),
                      ),
                      child: const Text('НЕ ЯВИЛСЯ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11)),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (onAddNote != null)
                  IconButton(
                    tooltip: 'Заметка о клиенте',
                    onPressed: () => onAddNote!(booking),
                    icon: const Icon(Icons.edit_note_rounded, size: 22),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Client Bookings List ───────────────────────────────────────────────────
class _ClientBookingsList extends StatelessWidget {
  final List<Booking> bookings;
  final String emptyText;
  final String emptySubtext;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;
  final void Function(Booking)? onCancel;
  final void Function(Booking)? onShowTicket;
  final void Function(Booking)? onReview;

  const _ClientBookingsList({
    required this.bookings,
    required this.emptyText,
    required this.emptySubtext,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.onCancel,
    this.onShowTicket,
    this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('📅', style: TextStyle(fontSize: 54)),
              const SizedBox(height: 16),
              Text(
                emptyText,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                emptySubtext,
                style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 13, height: 1.4),
                textAlign: TextAlign.center,
              ),
              if (emptyActionLabel != null && onEmptyAction != null) ...[
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: onEmptyAction,
                  child: Text(emptyActionLabel!),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: bookings.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (ctx, i) => _ClientBookingCard(
        booking: bookings[i],
        onCancel: onCancel,
        onShowTicket: onShowTicket,
        onReview: onReview,
      ).animate(delay: Duration(milliseconds: i * 50)).fadeIn(),
    );
  }
}

class _ClientBookingCard extends StatelessWidget {
  final Booking booking;
  final void Function(Booking)? onCancel;
  final void Function(Booking)? onShowTicket;
  final void Function(Booking)? onReview;

  const _ClientBookingCard({
    required this.booking,
    this.onCancel,
    this.onShowTicket,
    this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isUpcoming = booking.status == BookingStatus.pending || booking.status == BookingStatus.confirmed;

    return Container(
      decoration: AppTheme.glassBoxDecoration(context: context, radius: 22),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Date calendar box
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat('d').format(booking.date),
                        style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        DateFormat('MMM', 'ru').format(booking.date).toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),

                // Trainer & info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.trainerName,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${booking.priceItemName} · ${booking.timeSlot}',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (booking.clubName.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          booking.clubName,
                          style: TextStyle(
                            color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                            fontSize: 11,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      _StatusBadge(status: booking.status),
                    ],
                  ),
                ),

                // Price and payment status
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${booking.price.toInt()} ₽',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      booking.isPaid ? 'Оплачено' : 'В клубе',
                      style: TextStyle(
                        color: booking.isPaid
                            ? (isDark ? const Color(0xFF34D399) : const Color(0xFF059669))
                            : theme.colorScheme.outline,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Trainer feedback / comment
          if (booking.trainerComment != null && booking.trainerComment!.isNotEmpty) ...[
            const Divider(height: 0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.comment_outlined, size: 14),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Совет тренера: ${booking.trainerComment}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Review submitted
          if (booking.reviewSubmitted && booking.reviewStars != null) ...[
            const Divider(height: 0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  ...List.generate(5, (i) => Icon(
                    i < booking.reviewStars! ? Icons.star : Icons.star_outline,
                    size: 14,
                    color: Colors.amber,
                  )),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      booking.reviewText ?? '',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Actions
          if (onCancel != null || onReview != null || onShowTicket != null) ...[
            const Divider(height: 0),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  if (onShowTicket != null && isUpcoming) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => onShowTicket!(booking),
                        icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                        label: const Text('QR-БИЛЕТ', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (onCancel != null && isUpcoming)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => onCancel!(booking),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFF3B30),
                          backgroundColor: const Color(0xFFFF3B30).withValues(alpha: 0.1),
                        ),
                        child: const Text('ОТМЕНИТЬ'),
                      ),
                    ),
                  if (onReview != null &&
                      booking.status == BookingStatus.completed &&
                      !booking.reviewSubmitted) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => onReview!(booking),
                        icon: const Icon(Icons.star_outline, size: 16),
                        label: const Text('ОЦЕНИТЬ'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Status Badge ───────────────────────────────────────────────────────────
class _StatusBadge extends StatelessWidget {
  final BookingStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case BookingStatus.pending:
        color = Colors.amber;
      case BookingStatus.confirmed:
        color = const Color(0xFF10B981);
      case BookingStatus.completed:
        color = const Color(0xFF8E8E93);
      case BookingStatus.cancelled:
        color = const Color(0xFFFF3B30);
      case BookingStatus.noShow:
        color = const Color(0xFFF97316);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label.toUpperCase(),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

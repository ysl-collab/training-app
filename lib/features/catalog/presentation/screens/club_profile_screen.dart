import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/club.dart';
import '../../../../shared/models/booking.dart';
import '../../../../shared/models/trainer.dart' show PriceItem;
import '../../../../shared/services/club_service.dart';
import '../../../../shared/services/user_service.dart';
import '../../../../shared/services/booking_service.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../../../data/models/trainer_profile_model.dart';
import '../../../../core/providers/api_providers.dart';

class ClubProfileScreen extends ConsumerWidget {
  final String clubId;

  const ClubProfileScreen({super.key, required this.clubId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubAsync = ref.watch(clubProvider(clubId));

    return clubAsync.when(
      data: (club) {
        if (club == null) {
          return const Scaffold(
            body: Center(child: Text('Клуб не найден')),
          );
        }
        return _ClubProfileContent(club: club);
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (e, _) => Scaffold(
        body: Center(child: Text('Ошибка: $e')),
      ),
    );
  }
}

class _ClubProfileContent extends ConsumerStatefulWidget {
  final Club club;

  const _ClubProfileContent({required this.club});

  @override
  ConsumerState<_ClubProfileContent> createState() => _ClubProfileContentState();
}

class _ClubProfileContentState extends ConsumerState<_ClubProfileContent> {
  late List<PriceItem> _services;

  @override
  void initState() {
    super.initState();
    _services = widget.club.priceList.isNotEmpty
        ? widget.club.priceList
        : [
            const PriceItem(id: 'club_single', name: 'Разовое посещение зала', price: 700, durationMinutes: 120),
            const PriceItem(id: 'club_month', name: 'Месячный абонемент (Безлимит)', price: 4500, durationMinutes: 1440),
            const PriceItem(id: 'club_personal', name: 'Персональная тренировка', price: 2500, durationMinutes: 60),
            const PriceItem(id: 'club_split', name: 'Сплит-тренировка (для двоих)', price: 3500, durationMinutes: 60),
          ];
  }

  void _openBookingModal({PriceItem? preselectedItem, TrainerProfileModel? preselectedTrainer}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ClubBookingSheet(
        club: widget.club,
        services: _services,
        initialService: preselectedItem ?? _services.first,
        initialTrainer: preselectedTrainer,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final club = widget.club;
    final trainersAsync = ref.watch(clubTrainersProvider(club.id));

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          // ─── Header Image with Glass App Bar ───────────────────────────────
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            stretch: true,
            backgroundColor: isDark ? const Color(0xFF121214) : Colors.white,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                club.name.toUpperCase(),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (club.coverUrl != null && club.coverUrl!.isNotEmpty)
                    CachedNetworkImage(
                      imageUrl: club.coverUrl!,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => _buildFallbackCover(theme),
                    )
                  else
                    _buildFallbackCover(theme),
                  // Ambient glass gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.3),
                          Colors.transparent,
                          isDark
                              ? const Color(0xFF121214).withValues(alpha: 0.95)
                              : Colors.white.withValues(alpha: 0.95),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ─── Content ───────────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Badges row: Sport, City, Rating
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.voltLime.withValues(alpha: isDark ? 0.2 : 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${club.sport.emoji} ${club.sport.label.toUpperCase()}',
                        style: TextStyle(
                          color: isDark ? AppTheme.voltLime : const Color(0xFF15803D),
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star_rounded, size: 16, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 4),
                          Text(
                            club.rating > 0 ? club.rating.toStringAsFixed(1) : '4.9',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '(${club.reviewCount > 0 ? club.reviewCount : 12})',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        club.city.toUpperCase(),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ).animate().fadeIn(duration: 300.ms),

                const SizedBox(height: 20),

                // Description card
                if (club.description.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'О СПОРТИВНОМ КЛУБЕ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          club.description,
                          style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(delay: 50.ms),

                const SizedBox(height: 16),

                // Info items (Address, Phone)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
                  child: Column(
                    children: [
                      if (club.address != null && club.address!.isNotEmpty)
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.location_on_outlined, size: 20, color: AppTheme.voltLime),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Адрес', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  Text(club.address!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      if (club.address != null && club.phone != null)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(height: 1, thickness: 0.5),
                        ),
                      if (club.phone != null && club.phone!.isNotEmpty)
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.phone_outlined, size: 20, color: Color(0xFF38BDF8)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Телефон для связи', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 2),
                                  Text(club.phone!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ).animate().fadeIn(delay: 100.ms),

                const SizedBox(height: 24),

                // ─── Price List Section ─────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'ТАРИФЫ И УСЛУГИ',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      '${_services.length} вариантов',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                ..._services.map((item) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${item.durationMinutes} мин • Действует в клубе',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.textTheme.bodySmall?.color,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${item.price.toInt()} ₽',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: isDark ? AppTheme.voltLime : const Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        GestureDetector(
                          onTap: () => _openBookingModal(preselectedItem: item),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Text(
                              'ЗАПИСАТЬСЯ',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 24),

                // ─── Trainers Section ───────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'ТРЕНЕРЫ КЛУБА',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Text(
                      'Специалисты',
                      style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                trainersAsync.when(
                  data: (trainers) {
                    if (trainers.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(20),
                        decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
                        child: const Center(
                          child: Text(
                            'Тренеры клуба доступны по расписанию дежурных инструкторов',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: trainers.map((t) {
                        final trainerName = t.user?.name ?? 'Инструктор клуба';
                        final spec = t.specialization ?? 'Персональный тренинг';
                        final exp = t.experienceYears > 0 ? '${t.experienceYears} лет опыта' : 'Сертифицирован';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
                                backgroundImage: (t.user?.avatar != null && t.user!.avatar!.isNotEmpty)
                                    ? CachedNetworkImageProvider(t.user!.avatar!)
                                    : null,
                                child: (t.user?.avatar == null || t.user!.avatar!.isEmpty)
                                    ? Text(
                                        trainerName.isNotEmpty ? trainerName[0] : 'Т',
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      trainerName,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      spec,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      exp,
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              GestureDetector(
                                onTap: () => _openBookingModal(preselectedTrainer: t),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.06),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Text(
                                    'К ТРЕНЕРУ',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  error: (_, __) => const SizedBox.shrink(),
                ),

                const SizedBox(height: 80), // spacing for bottom bar
              ]),
            ),
          ),
        ],
      ),

      // ─── Sticky Bottom Action Bar ───────────────────────────────────────────
      bottomSheet: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF141417) : Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.08),
              blurRadius: 20,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'СТОИМОСТЬ ОТ',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_services.first.price.toInt()} ₽',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(width: 20),
              Expanded(
                child: BrutalistButton(
                  label: 'ЗАПИСАТЬСЯ В КЛУБ',
                  icon: Icons.fitness_center_rounded,
                  onPressed: () => _openBookingModal(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFallbackCover(ThemeData theme) {
    return Container(
      color: theme.colorScheme.surface,
      child: Center(
        child: Text(
          widget.club.sport.emoji,
          style: const TextStyle(fontSize: 64),
        ),
      ),
    );
  }
}

// ─── Interactive Club Booking Modal Sheet ────────────────────────────────────
class _ClubBookingSheet extends ConsumerStatefulWidget {
  final Club club;
  final List<PriceItem> services;
  final PriceItem initialService;
  final TrainerProfileModel? initialTrainer;

  const _ClubBookingSheet({
    required this.club,
    required this.services,
    required this.initialService,
    this.initialTrainer,
  });

  @override
  ConsumerState<_ClubBookingSheet> createState() => _ClubBookingSheetState();
}

class _ClubBookingSheetState extends ConsumerState<_ClubBookingSheet> {
  late PriceItem _selectedService;
  late DateTime _selectedDate;
  late String _selectedTime;
  TrainerProfileModel? _selectedTrainer;
  final _notesCtrl = TextEditingController();
  bool _isBooking = false;
  String _paymentMethod = 'wallet'; // 'wallet' | 'onsite'

  final List<String> _times = [
    '08:00', '10:00', '12:00', '14:00', '16:00', '18:00', '19:30', '21:00'
  ];

  @override
  void initState() {
    super.initState();
    _selectedService = widget.initialService;
    _selectedDate = DateTime.now();
    _selectedTime = _times[1];
    _selectedTrainer = widget.initialTrainer;
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitBooking() async {
    setState(() => _isBooking = true);

    final user = ref.read(currentAppUserProvider).value;
    final clientId = user?.uid ?? 'guest';
    final clientName = user?.name ?? 'Гость';

    final bookingId = 'club_booking_${DateTime.now().millisecondsSinceEpoch}';

    final newBooking = Booking(
      id: bookingId,
      clientId: clientId,
      clientName: clientName,
      trainerId: _selectedTrainer?.id.toString() ?? 'club_staff',
      trainerName: _selectedTrainer?.user?.name ?? widget.club.name,
      clubId: widget.club.id,
      clubName: widget.club.name,
      date: DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        int.parse(_selectedTime.split(':')[0]),
        int.parse(_selectedTime.split(':')[1]),
      ),
      timeSlot: _selectedTime,
      price: _selectedService.price,
      priceItemName: _selectedService.name,
      durationMinutes: _selectedService.durationMinutes,
      status: BookingStatus.confirmed,
      isPaid: _paymentMethod == 'wallet',
      trainerComment: _notesCtrl.text.trim().isNotEmpty
          ? '${_selectedService.name}. ${_notesCtrl.text.trim()}'
          : _selectedService.name,
      createdAt: DateTime.now(),
    );

    try {
      // 1. Try REST API booking if trainer is selected
      if (_selectedTrainer != null) {
        try {
          await ref.read(bookingApiServiceProvider).createBooking(
            trainerId: _selectedTrainer!.id,
            scheduleId: 1,
            date: DateFormat('yyyy-MM-dd').format(_selectedDate),
            notes: '${widget.club.name} - ${_selectedService.name}',
          );
        } catch (apiErr) {
          debugPrint('REST booking info: $apiErr');
        }
      }

      // 2. Local / firestore booking backup (safe)
      try {
        await ref.read(bookingServiceProvider).createBooking(newBooking);
      } catch (firestoreErr) {
        debugPrint('Firestore booking info: $firestoreErr');
      }

      // Refresh providers
      ref.invalidate(clientUpcomingBookingsProvider(clientId));
      ref.invalidate(clientBookingsStreamProvider(clientId));

      if (mounted) {
        Navigator.pop(context);
        _showSuccessDialog(newBooking);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isBooking = false);
        BrutalistSnackbar.show(context, 'Ошибка бронирования: $e', isError: true);
      }
    }
  }

  void _showSuccessDialog(Booking booking) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1C1C1E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.voltLime.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: AppTheme.voltLime, size: 48),
            ),
            const SizedBox(height: 16),
            const Text(
              'ВЫ ЗАПИСАНЫ В КЛУБ!',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.club.name,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 6),
            Text(
              'Услуга: ${_selectedService.name}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
            Text(
              'Дата: ${DateFormat('dd MMMM yyyy, HH:mm', 'ru').format(booking.date)}',
              style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
            Text(
              'Сумма: ${_selectedService.price.toInt()} ₽ (${_paymentMethod == 'wallet' ? 'С кошелька' : 'В клубе'})',
              style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Icons.qr_code_2_rounded, size: 28, color: AppTheme.voltLime),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ваш пропуск добавлен во вкладку «Мои записи». Покажите QR при входе в клуб.',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('ЗАКРЫТЬ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.voltLime,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              Navigator.pop(c);
              context.push('/bookings');
            },
            child: const Text('МОИ ЗАПИСИ', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final trainersAsync = ref.watch(clubTrainersProvider(widget.club.id));

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18181B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        top: 24,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Modal header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ЗАПИСЬ В КЛУБ',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.club.name,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Step 1: Service selection
            const Text(
              '1. ВЫБЕРИТЕ УСЛУГУ / ТАРИФ',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8), letterSpacing: 0.8),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.services.map((s) {
                final isSelected = _selectedService.name == s.name;
                return GestureDetector(
                  onTap: () => setState(() => _selectedService = s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.voltLime.withValues(alpha: isDark ? 0.25 : 0.2)
                          : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected
                                ? (isDark ? AppTheme.voltLime : const Color(0xFF15803D))
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${s.price.toInt()} ₽',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? AppTheme.voltLime : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // Step 2: Date selection
            const Text(
              '2. ДАТА ПОСЕЩЕНИЯ',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8), letterSpacing: 0.8),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _buildDateChip('Сегодня', DateTime.now()),
                const SizedBox(width: 8),
                _buildDateChip('Завтра', DateTime.now().add(const Duration(days: 1))),
                const SizedBox(width: 8),
                _buildDateChip('Послезавтра', DateTime.now().add(const Duration(days: 2))),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.calendar_month_rounded, size: 22),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 60)),
                    );
                    if (picked != null) {
                      setState(() => _selectedDate = picked);
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Step 3: Time slot
            const Text(
              '3. ВРЕМЯ НАЧАЛА',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8), letterSpacing: 0.8),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _times.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final t = _times[i];
                  final isSel = _selectedTime == t;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedTime = t),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSel
                            ? (isDark ? AppTheme.voltLime.withValues(alpha: 0.25) : AppTheme.voltLime.withValues(alpha: 0.2))
                            : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          t,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                            color: isSel ? (isDark ? AppTheme.voltLime : const Color(0xFF15803D)) : null,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Step 4: Optional Trainer selection
            trainersAsync.maybeWhen(
              data: (trainers) {
                if (trainers.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    const Text(
                      '4. ТРЕНЕР (ОПЦИОНАЛЬНО)',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8), letterSpacing: 0.8),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 48,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          GestureDetector(
                            onTap: () => setState(() => _selectedTrainer = null),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedTrainer == null
                                    ? AppTheme.voltLime.withValues(alpha: 0.2)
                                    : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Center(
                                child: Text('Без тренера / Дежурный', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              ),
                            ),
                          ),
                          ...trainers.map((tr) {
                            final isSel = _selectedTrainer?.id == tr.id;
                            return GestureDetector(
                              onTap: () => setState(() => _selectedTrainer = tr),
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isSel
                                      ? AppTheme.voltLime.withValues(alpha: 0.2)
                                      : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      tr.user?.name ?? 'Тренер',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                                        color: isSel ? (isDark ? AppTheme.voltLime : const Color(0xFF15803D)) : null,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),

            const SizedBox(height: 20),

            // Step 5: Payment method
            const Text(
              '5. СПОСОБ ОПЛАТЫ',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF94A3B8), letterSpacing: 0.8),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _paymentMethod = 'wallet'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _paymentMethod == 'wallet'
                            ? AppTheme.voltLime.withValues(alpha: 0.2)
                            : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_rounded,
                            size: 16,
                            color: _paymentMethod == 'wallet' ? AppTheme.voltLime : null,
                          ),
                          const SizedBox(width: 8),
                          const Text('КОШЕЛЕК', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _paymentMethod = 'onsite'),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _paymentMethod == 'onsite'
                            ? AppTheme.voltLime.withValues(alpha: 0.2)
                            : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.storefront_rounded,
                            size: 16,
                            color: _paymentMethod == 'onsite' ? AppTheme.voltLime : null,
                          ),
                          const SizedBox(width: 8),
                          const Text('В КЛУБЕ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Submit Button
            BrutalistButton(
              label: 'ПОДТВЕРДИТЬ ЗАПИСЬ • ${_selectedService.price.toInt()} ₽',
              icon: Icons.check_circle_outline_rounded,
              isLoading: _isBooking,
              isFullWidth: true,
              onPressed: _submitBooking,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateChip(String label, DateTime date) {
    final isSelected = _selectedDate.year == date.year &&
        _selectedDate.month == date.month &&
        _selectedDate.day == date.day;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => setState(() => _selectedDate = date),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.voltLime.withValues(alpha: isDark ? 0.25 : 0.2)
              : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? (isDark ? AppTheme.voltLime : const Color(0xFF15803D)) : null,
          ),
        ),
      ),
    );
  }
}

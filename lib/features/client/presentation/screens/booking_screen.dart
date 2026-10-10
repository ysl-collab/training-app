import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../shared/services/user_service.dart';
import '../../../../shared/services/booking_service.dart';
import '../../../../features/trainer/presentation/screens/trainer_profile_screen.dart';
import '../../../../shared/models/booking.dart';
import '../../../../shared/models/trainer.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/services/wallet_service.dart';
import '../../../../shared/services/notification_service.dart';
import '../../../../core/providers/api_providers.dart';
import '../../../../data/models/available_slot_model.dart';
import '../../../../core/api/api_exception.dart';

class BookingScreen extends ConsumerStatefulWidget {
  final String trainerId;

  const BookingScreen({super.key, required this.trainerId});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  TimeSlot? _selectedSlot;
  AvailableSlotModel? _selectedApiSlot;
  PriceItem? _selectedPrice;
  bool _loading = false;
  int _step = 0; // 0=date/slot, 1=price, 2=confirm
  bool _payWithWallet = true; // Prepayment via in-app wallet

  int? get _trainerNumericId {
    final digits = widget.trainerId.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isNotEmpty ? int.tryParse(digits) : null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trainerAsync = ref.watch(trainerProfileProvider(widget.trainerId));

    return trainerAsync.when(
      data: (trainer) {
        final currentTrainer = trainer ??
            TrainerService.fallbackTrainers.firstWhere(
              (t) => t.uid == widget.trainerId,
              orElse: () => TrainerService.fallbackTrainers.first,
            );
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            elevation: 0,
            scrolledUnderElevation: 0,
            backgroundColor: Colors.transparent,
            title: Text(
              'ЗАПИСЬ · ${currentTrainer.name.split(' ').first.toUpperCase()}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          body: _step == 0
              ? _buildDateStep(theme, currentTrainer)
              : _step == 1
                  ? _buildPriceStep(theme, currentTrainer)
                  : _buildConfirmStep(theme, currentTrainer),
          bottomNavigationBar: _buildBottomBar(context, theme, currentTrainer),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
    );
  }

  Widget _buildDateStep(ThemeData theme, Trainer trainer) {
    final isDark = theme.brightness == Brightness.dark;
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDay);
    final trainerNumId = _trainerNumericId;

    // Watch API available slots if numeric ID available
    final apiSlotsAsync = trainerNumId != null
        ? ref.watch(availableSlotsProvider((trainerNumId, dateStr)))
        : null;

    final dayKey = _getDayKey(_selectedDay);
    final fallbackSlots = trainer.schedule[dayKey] ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step indicator
          const _StepIndicator(currentStep: 0),
          const SizedBox(height: 20),

          // Calendar Card (Borderless, translucent glass)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: AppTheme.glassBoxDecoration(
              context: context,
              radius: 24,
            ),
            child: TableCalendar(
              firstDay: DateTime.now(),
              lastDay: DateTime.now().add(const Duration(days: 60)),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
              onDaySelected: (selected, focused) {
                setState(() {
                  _selectedDay = selected;
                  _focusedDay = focused;
                  _selectedSlot = null;
                  _selectedApiSlot = null;
                });
              },
              calendarStyle: CalendarStyle(
                selectedDecoration: BoxDecoration(
                  color: isDark ? Colors.white : Colors.black,
                  shape: BoxShape.circle,
                ),
                selectedTextStyle: TextStyle(
                  color: isDark ? Colors.black : Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                todayDecoration: BoxDecoration(
                  color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                todayTextStyle: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w700,
                ),
                weekendTextStyle: TextStyle(color: theme.textTheme.bodyMedium?.color),
                defaultTextStyle: TextStyle(color: theme.textTheme.bodyMedium?.color),
              ),
              headerStyle: HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                leftChevronIcon: Icon(Icons.chevron_left, color: theme.colorScheme.onSurface),
                rightChevronIcon: Icon(Icons.chevron_right, color: theme.colorScheme.onSurface),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Time slots title
          Row(
            children: [
              Text(
                'ДОСТУПНЫЕ СЛОТЫ',
                style: theme.textTheme.labelLarge?.copyWith(letterSpacing: 0.5),
              ),
              const Spacer(),
              Text(
                DateFormat('d MMMM', 'ru').format(_selectedDay),
                style: TextStyle(
                  fontSize: 12,
                  color: theme.textTheme.bodySmall?.color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Render slots (API slots or fallback)
          if (apiSlotsAsync != null)
            apiSlotsAsync.when(
              data: (resp) => _buildApiSlotsGrid(theme, resp.slots),
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              error: (_, __) => _buildFallbackSlotsGrid(theme, fallbackSlots),
            )
          else
            _buildFallbackSlotsGrid(theme, fallbackSlots),
        ],
      ),
    );
  }

  Widget _buildApiSlotsGrid(ThemeData theme, List<AvailableSlotModel> slots) {
    final isDark = theme.brightness == Brightness.dark;

    if (slots.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
        child: Center(
          child: Text(
            'На выбранную дату нет слотов для записи',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: slots.map((slot) {
        final isSelected = _selectedApiSlot?.scheduleId == slot.scheduleId;
        final isAvailable = slot.isAvailable;
        final isOnBreak = slot.isOnBreak;
        final isFullyBooked = slot.isFullyBooked;

        Color bgColor;
        Color textColor;
        Widget? trailingIcon;

        if (isAvailable) {
          if (isSelected) {
            bgColor = isDark ? Colors.white : Colors.black;
            textColor = isDark ? Colors.black : Colors.white;
          } else {
            bgColor = isDark
                ? Colors.white.withValues(alpha: 0.09)
                : Colors.black.withValues(alpha: 0.05);
            textColor = theme.colorScheme.onSurface;
          }
        } else if (isOnBreak) {
          bgColor = isDark
              ? const Color(0xFF2C2C2E).withValues(alpha: 0.5)
              : const Color(0xFFE5E5EA).withValues(alpha: 0.5);
          textColor = theme.colorScheme.outline;
          trailingIcon = const Icon(Icons.nightlight_round, size: 12, color: Colors.amber);
        } else {
          // Fully booked
          bgColor = isDark
              ? const Color(0xFF2C2C2E).withValues(alpha: 0.4)
              : const Color(0xFFE5E5EA).withValues(alpha: 0.4);
          textColor = theme.colorScheme.outline;
          trailingIcon = const Icon(Icons.block, size: 12, color: Colors.grey);
        }

        return GestureDetector(
          onTap: () {
            if (!isAvailable) {
              if (isOnBreak) {
                BrutalistSnackbar.show(
                  context,
                  slot.breakTitle != null && slot.breakTitle!.isNotEmpty
                      ? 'Тренер на перерыве: ${slot.breakTitle}'
                      : 'Тренер находится на перерыве в это время',
                  isError: false,
                );
              } else if (isFullyBooked) {
                BrutalistSnackbar.show(context, 'Этот слот уже полностью занят', isError: false);
              }
              return;
            }

            setState(() {
              if (isSelected) {
                _selectedApiSlot = null;
                _selectedSlot = null;
              } else {
                _selectedApiSlot = slot;
                _selectedSlot = TimeSlot(
                  startTime: slot.startTime,
                  endTime: slot.endTime,
                  isAvailable: true,
                );
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      )
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${slot.startTime} - ${slot.endTime}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: textColor,
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 6),
                  trailingIcon,
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFallbackSlotsGrid(ThemeData theme, List<TimeSlot> slots) {
    final isDark = theme.brightness == Brightness.dark;

    if (slots.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: AppTheme.glassBoxDecoration(context: context, radius: 20),
        child: Center(
          child: Text(
            'Нет свободных слотов',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
          ),
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: slots.where((s) => s.isAvailable).map((slot) {
        final isSelected = _selectedSlot == slot;
        final bgColor = isSelected
            ? (isDark ? Colors.white : Colors.black)
            : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.05));
        final textColor = isSelected
            ? (isDark ? Colors.black : Colors.white)
            : theme.colorScheme.onSurface;

        return GestureDetector(
          onTap: () => setState(() => _selectedSlot = isSelected ? null : slot),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              slot.toString(),
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPriceStep(ThemeData theme, Trainer trainer) {
    final isDark = theme.brightness == Brightness.dark;
    final prices = trainer.priceList.isNotEmpty
        ? trainer.priceList
        : const [
            PriceItem(
              id: 'default',
              name: 'Индивидуальная тренировка',
              durationMinutes: 60,
              price: 1500,
            ),
          ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepIndicator(currentStep: 1),
          const SizedBox(height: 24),
          Text('ВЫБЕРИТЕ УСЛУГУ', style: theme.textTheme.labelLarge),
          const SizedBox(height: 12),

          ...prices.map((price) {
            final isSelected = _selectedPrice?.id == price.id;
            final cardBg = isSelected
                ? (isDark ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.08))
                : (isDark ? const Color(0xFF1C1C1E).withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.85));

            return GestureDetector(
              onTap: () => setState(() => _selectedPrice = price),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? (isDark ? Colors.white : Colors.black)
                            : Colors.transparent,
                        border: isSelected
                            ? null
                            : Border.all(
                                color: isDark ? Colors.white30 : Colors.black26,
                                width: 1.5,
                              ),
                      ),
                      child: isSelected
                          ? Icon(
                              Icons.check,
                              size: 14,
                              color: isDark ? Colors.black : Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            price.name,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${price.durationMinutes} минут',
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                          if (price.description != null)
                            Text(
                              price.description!,
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      '${price.price.toInt()} ₽',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ).animate(delay: Duration(milliseconds: prices.indexOf(price) * 60)).fadeIn();
          }),
        ],
      ),
    );
  }

  Widget _buildConfirmStep(ThemeData theme, Trainer trainer) {
    final isDark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _StepIndicator(currentStep: 2),
          const SizedBox(height: 24),
          Text('ПОДТВЕРЖДЕНИЕ', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 20),

          // Main Confirmation Card (Translucent Glass, No Border)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: AppTheme.glassBoxDecoration(context: context, radius: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ConfirmRow(label: 'ТРЕНЕР', value: trainer.name),
                const SizedBox(height: 14),
                _ConfirmRow(
                  label: 'ДАТА',
                  value: DateFormat('d MMMM yyyy', 'ru').format(_selectedDay),
                ),
                const SizedBox(height: 14),
                _ConfirmRow(
                  label: 'ВРЕМЯ',
                  value: _selectedApiSlot != null
                      ? '${_selectedApiSlot!.startTime} - ${_selectedApiSlot!.endTime}'
                      : _selectedSlot?.toString() ?? '-',
                ),
                const SizedBox(height: 14),
                _ConfirmRow(label: 'УСЛУГА', value: _selectedPrice?.name ?? '-'),
                const SizedBox(height: 14),
                _ConfirmRow(
                  label: 'ДЛИТЕЛЬНОСТЬ',
                  value: '${_selectedPrice?.durationMinutes ?? 60} мин',
                ),
                const Divider(height: 28),
                Row(
                  children: [
                    const Text('ИТОГО К ОПЛАТЕ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    const Spacer(),
                    Text(
                      '${_selectedPrice?.price.toInt() ?? 0} ₽',
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(),

          const SizedBox(height: 24),

          // Payment Option Selector
          Text('СПОСОБ ОПЛАТЫ', style: theme.textTheme.labelMedium),
          const SizedBox(height: 10),

          Consumer(
            builder: (context, ref, _) {
              final wallet = ref.watch(walletProvider);
              final price = _selectedPrice?.price ?? 0;
              final hasEnough = wallet.balance >= price;

              return Column(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _payWithWallet = true),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _payWithWallet
                            ? (isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.08))
                            : (isDark ? const Color(0xFF1C1C1E).withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.85)),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                            blurRadius: 14,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _payWithWallet ? Icons.check_circle : Icons.radio_button_off,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Text('Кошелёк МоиТренировки', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                    SizedBox(width: 8),
                                    Text('ПРЕДОПЛАТА', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 10)),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Баланс: ${wallet.balance.toInt()} ₽ ${hasEnough ? "(Достаточно)" : "(Недостаточно средств)"}',
                                  style: TextStyle(
                                    color: hasEnough ? theme.textTheme.bodySmall?.color : Colors.redAccent,
                                    fontSize: 12,
                                    fontWeight: hasEnough ? FontWeight.normal : FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.account_balance_wallet_outlined, color: theme.colorScheme.onSurface, size: 22),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  GestureDetector(
                    onTap: () => setState(() => _payWithWallet = false),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: !_payWithWallet
                            ? (isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.08))
                            : (isDark ? const Color(0xFF1C1C1E).withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.85)),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                            blurRadius: 14,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            !_payWithWallet ? Icons.check_circle : Icons.radio_button_off,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Оплата на месте в клубе', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                const SizedBox(height: 2),
                                Text(
                                  'Наличными или картой администратору перед началом',
                                  style: TextStyle(color: theme.textTheme.bodySmall?.color, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.storefront_outlined, color: theme.colorScheme.onSurface, size: 22),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context, ThemeData theme, Trainer trainer) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: _step < 2
            ? BrutalistButton(
                label: _step == 0 ? 'ДАЛЕЕ: ВЫБОР УСЛУГИ' : 'ДАЛЕЕ: ПОДТВЕРЖДЕНИЕ',
                onPressed: _canProceed() ? () => setState(() => _step++) : null,
                isFullWidth: true,
              )
            : BrutalistButton(
                label: _payWithWallet ? 'ОПЛАТИТЬ И ЗАПИСАТЬСЯ' : 'ПОДТВЕРДИТЬ ЗАПИСЬ',
                onPressed: () => _confirmBooking(trainer),
                isLoading: _loading,
                isFullWidth: true,
              ),
      ),
    );
  }

  bool _canProceed() {
    if (_step == 0) return _selectedSlot != null || _selectedApiSlot != null;
    if (_step == 1) return _selectedPrice != null;
    return true;
  }

  String _getDayKey(DateTime day) {
    const keys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    return keys[day.weekday - 1];
  }

  Future<void> _confirmBooking(Trainer trainer) async {
    if ((_selectedSlot == null && _selectedApiSlot == null) || _selectedPrice == null) return;
    setState(() => _loading = true);

    try {
      final user = await ref.read(currentAppUserProvider.future);
      if (user == null) throw Exception('Не авторизован');

      final dateFormatted = DateFormat('yyyy-MM-dd').format(_selectedDay);
      final price = _selectedPrice!.price;

      // Check wallet prepayment
      if (_payWithWallet) {
        final wallet = ref.read(walletProvider);
        if (wallet.balance < price) {
          if (mounted) {
            final topUp = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('НЕДОСТАТОЧНО СРЕДСТВ'),
                content: Text(
                  'На балансе: ${wallet.balance.toInt()} ₽.\nК оплате: ${price.toInt()} ₽.\nХотите пополнить кошелёк сейчас или оплатить на месте?',
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      setState(() => _payWithWallet = false);
                      Navigator.pop(ctx, false);
                    },
                    child: const Text('ОПЛАТИТЬ НА МЕСТЕ'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('ПОПОЛНИТЬ КОШЕЛЁК'),
                  ),
                ],
              ),
            );

            if (topUp == true) {
              if (mounted) context.push('/wallet');
              return;
            }
          }
        }
      }

      // API Backend Booking Call (Section 3.2 of API_INTEGRATION_GUIDE.md)
      final trainerNumId = _trainerNumericId;
      if (trainerNumId != null) {
        try {
          await ref.read(bookingApiServiceProvider).createBooking(
            trainerId: trainerNumId,
            scheduleId: _selectedApiSlot?.scheduleId,
            date: dateFormatted,
            notes: _selectedPrice!.name,
          );
        } on ApiException catch (apiErr) {
          // Section 7.3: Specific code check for 422 TRAINER_ON_BREAK
          if (apiErr.statusCode == 422 || apiErr.message.contains('TRAINER_ON_BREAK') || apiErr.message.contains('перерыв')) {
            if (mounted) {
              BrutalistSnackbar.show(
                context,
                'Тренер находится на перерыве в это время. Пожалуйста, выберите другой слот.',
                isError: true,
              );
            }
            return;
          }
        } catch (_) {
          // Silently proceed to Firestore backup if offline
        }
      }

      // Firestore sync/backup
      final booking = Booking(
        id: '',
        clientId: user.uid,
        clientName: user.name,
        clientPhotoUrl: user.photoUrl,
        trainerId: trainer.uid,
        trainerName: trainer.name,
        clubId: trainer.clubIds.isNotEmpty ? trainer.clubIds.first : '',
        clubName: 'World Class Fitness',
        date: _selectedDay,
        timeSlot: _selectedApiSlot != null
            ? '${_selectedApiSlot!.startTime} - ${_selectedApiSlot!.endTime}'
            : _selectedSlot.toString(),
        status: BookingStatus.confirmed,
        price: price,
        priceItemName: _selectedPrice!.name,
        durationMinutes: _selectedPrice!.durationMinutes,
        isPaid: _payWithWallet,
        createdAt: DateTime.now(),
      );

      final bookingId = await ref.read(bookingServiceProvider).createBooking(booking);

      if (_payWithWallet) {
        await ref.read(walletProvider.notifier).pay(
          price,
          'Предоплата тренировки: ${trainer.name} (${_selectedPrice!.name})',
          bookingId: bookingId,
        );
      }

      // Notification
      await ref.read(notificationServiceProvider).scheduleWorkoutReminder(
        trainerName: trainer.name,
        bookingTime: _selectedDay,
      );

      // Invalidate available slots cache & reactive providers
      if (trainerNumId != null) {
        ref.invalidate(availableSlotsProvider((trainerNumId, dateFormatted)));
        ref.invalidate(trainerAllBookingsStreamProvider(trainerNumId.toString()));
        ref.invalidate(trainerBookingsForDayProvider((trainerNumId.toString(), _selectedDay)));
      }
      ref.invalidate(clientBookingsStreamProvider(user.uid));
      ref.invalidate(clientUpcomingBookingsProvider(user.uid));
      ref.invalidate(trainerAllBookingsStreamProvider(trainer.uid));
      ref.invalidate(trainerBookingsForDayProvider((trainer.uid, _selectedDay)));
      ref.invalidate(bookingsForUserProvider(user));

      if (mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Theme.of(ctx).brightness == Brightness.dark ? const Color(0xFF1C1C1E) : Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.check_rounded, color: Theme.of(ctx).colorScheme.onPrimary, size: 36),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Запись подтверждена!',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Тренировка с тренером ${trainer.name} забронирована на $dateFormatted',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.go('/bookings');
                      },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('К СПИСКУ ЗАПИСЕЙ', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) BrutalistSnackbar.show(context, 'Ошибка: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _StepIndicator extends StatelessWidget {
  final int currentStep;
  const _StepIndicator({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final labels = ['ДАТА И ВРЕМЯ', 'УСЛУГА', 'ПОДТВЕРЖДЕНИЕ'];

    return Row(
      children: List.generate(3, (i) {
        final isActive = i == currentStep;
        final isDone = i < currentStep;

        final badgeBg = isDone || isActive
            ? (isDark ? Colors.white : Colors.black)
            : (isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05));
        final badgeFg = isDone || isActive
            ? (isDark ? Colors.black : Colors.white)
            : theme.colorScheme.outline;

        return Expanded(
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: isDone
                      ? Icon(Icons.check, size: 12, color: badgeFg)
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: badgeFg,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: isActive ? theme.colorScheme.onSurface : theme.colorScheme.outline,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (i < 2)
                Container(
                  width: 12,
                  height: 1,
                  color: theme.dividerColor,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _ConfirmRow extends StatelessWidget {
  final String label;
  final String value;

  const _ConfirmRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(label, style: theme.textTheme.labelSmall),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
      ],
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/services/user_service.dart';

class TrainerQrScreen extends ConsumerStatefulWidget {
  const TrainerQrScreen({super.key});

  @override
  ConsumerState<TrainerQrScreen> createState() => _TrainerQrScreenState();
}

class _TrainerQrScreenState extends ConsumerState<TrainerQrScreen> {
  bool _isDynamicMode = true;
  int _secondsRemaining = 60;
  Timer? _timer;
  int _sessionTimestamp = DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (mounted) {
        setState(() {
          if (_secondsRemaining > 1) {
            _secondsRemaining--;
          } else {
            _secondsRemaining = 60;
            _sessionTimestamp = DateTime.now().millisecondsSinceEpoch;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentAppUserProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ГЕНЕРАТОР QR-КОДА'),
      ),
      body: userAsync.when(
        data: (user) {
          if (user == null) return const Center(child: CircularProgressIndicator(color: Colors.white));

          final qrData = _isDynamicMode
              ? 'trainbook://checkin?trainer=${user.uid}&ts=$_sessionTimestamp&token=${(_sessionTimestamp ^ 0xABCD).toRadixString(16)}'
              : 'trainbook://trainer/${user.uid}';

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Mode Toggle (Profile QR vs Dynamic Check-in QR)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppTheme.appleDarkSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.appleDarkBorder, width: 1),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isDynamicMode = true),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _isDynamicMode ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: Text(
                                'ДИНАМИЧЕСКИЙ QR',
                                style: TextStyle(
                                  color: _isDynamicMode ? Colors.black : AppTheme.appleSystemGray,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isDynamicMode = false),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: !_isDynamicMode ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: Text(
                                'ПРОФИЛЬ ТРЕНЕРА',
                                style: TextStyle(
                                  color: !_isDynamicMode ? Colors.black : AppTheme.appleSystemGray,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  _isDynamicMode ? 'УНИКАЛЬНЫЙ ЧЕК-ИН QR' : 'ПОКАЖИ КЛИЕНТУ ДЛЯ ЗАПИСИ',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _isDynamicMode
                      ? 'Код автоматически обновляется раз в 60 секунд для защиты от подделок и скриншотов.'
                      : 'Клиент сканирует код и сразу переходит к записи на тренировку с вами.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppTheme.appleSystemGray),
                ),

                const SizedBox(height: 28),

                // Apple-style QR Card
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 30,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        QrImageView(
                          data: qrData,
                          version: QrVersions.auto,
                          size: 220,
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
                        const SizedBox(height: 16),
                        Text(
                          user.name.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.black,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '«МОИТРЕНИРОВКИ» · ВЕРИФИЦИРОВАНО',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF636366),
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ).animate().scale(begin: const Offset(0.94, 0.94)),

                const SizedBox(height: 24),

                // Countdown Pill for Dynamic Mode
                if (_isDynamicMode)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppTheme.appleDarkSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.appleDarkBorder, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            value: _secondsRemaining / 60,
                            strokeWidth: 2,
                            color: Colors.white,
                            backgroundColor: AppTheme.appleDarkElevated,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Обновление через $_secondsRemaining сек',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 32),

                // Share Button (Apple Monochrome style)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Share.share(
                      'Запишитесь ко мне на тренировку в приложении «МоиТренировки»!\nСсылка: $qrData',
                      subject: 'МоиТренировки — ${user.name}',
                    ),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('ПОДЕЛИТЬСЯ QR-ССЫЛКОЙ', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Colors.white)),
        error: (e, _) => Center(child: Text('Ошибка: $e')),
      ),
    );
  }
}

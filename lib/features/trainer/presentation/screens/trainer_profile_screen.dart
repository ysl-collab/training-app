import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../shared/services/user_service.dart';
import '../../../../shared/models/trainer.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/stock_photos.dart';

final trainerProfileProvider = StreamProvider.family<Trainer?, String>((ref, uid) {
  return ref.watch(trainerServiceProvider).watchTrainer(uid);
});

class TrainerProfileScreen extends ConsumerWidget {
  final String trainerId;

  const TrainerProfileScreen({super.key, required this.trainerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trainerAsync = ref.watch(trainerProfileProvider(trainerId));

    return Scaffold(
      body: trainerAsync.when(
        data: (trainer) {
          if (trainer == null) {
            // Provide fallback trainer mockup so user can immediately preview
            final fallback = Trainer(
              uid: trainerId,
              name: 'Chris Heria',
              email: 'chris@heria.pro',
              photoUrl: StockPhotos.trainerChrisHeria,
              city: 'Москва',
              bio: 'Профессиональный атлет калистеники и функционального тренинга. Автор всемирно известных методик тренировок с собственным весом и взрывной силы.',
              specializations: ['Калистеника', 'Кроссфит', 'Выносливость'],
              rating: 4.8,
              reviewCount: 174,
              priceList: const [
                PriceItem(id: 'p1', name: 'Персональная тренировка по калистенике', price: 4500, durationMinutes: 60),
                PriceItem(id: 'p2', name: 'Интенсивная постановка элементов (горизонт, флаг)', price: 6000, durationMinutes: 75),
              ],
            );
            return _TrainerProfileContent(trainer: fallback);
          }
          return _TrainerProfileContent(trainer: trainer);
        },
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator(color: AppTheme.voltLime)),
        ),
        error: (e, _) => Scaffold(body: Center(child: Text('Ошибка: $e'))),
      ),
    );
  }
}

class _TrainerProfileContent extends ConsumerWidget {
  final Trainer trainer;

  const _TrainerProfileContent({required this.trainer});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = trainer.photoUrl ?? StockPhotos.trainerChrisHeria;

    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            // ── Hero Portrait Image (Matching Image 2) ─────────────────────
            SliverAppBar(
              expandedHeight: 380,
              pinned: true,
              backgroundColor: Colors.black,
              leading: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
                ),
                onPressed: () => context.pop(),
              ),
              actions: [
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.bookmark_outline_rounded, color: Colors.white, size: 20),
                  ),
                  onPressed: () {},
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: photo,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(color: const Color(0xFF151922)),
                    ),
                    // Dark dramatic gradient
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Color(0x99000000),
                            Color(0xFF07090E),
                          ],
                          stops: [0.0, 0.6, 1.0],
                        ),
                      ),
                    ),
                    // Trainer Name Overlay
                    Positioned(
                      bottom: 24,
                      left: 20,
                      right: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trainer.name,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.voltLime,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'HIGH INTENSITY TRAINER',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (trainer.city != null)
                                Text(
                                  trainer.city!,
                                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Body Content ───────────────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // 1. Bento Stats Grid (7 years, 88 completed, 32 active)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131824),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFF263145), width: 1.5),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatItem(value: '7 лет', label: 'ОПЫТ'),
                        Container(width: 1, height: 36, color: const Color(0xFF263145)),
                        _StatItem(value: '88', label: 'ПРОВЕДЕНО'),
                        Container(width: 1, height: 36, color: const Color(0xFF263145)),
                        _StatItem(value: '32', label: 'АТЛЕТА'),
                      ],
                    ),
                  ).animate().fadeIn(duration: 400.ms),

                  const SizedBox(height: 24),

                  // 2. About section
                  const Text(
                    'О ТРЕНЕРЕ',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.voltLime,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    trainer.bio ?? 'Сертифицированный тренер с многолетним опытом ведения атлетов.',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFFCBD5E1),
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // 3. Exercise Drill Sequence (Push Ups, 90° Hold, etc.)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text(
                        'ПРОГРАММА УПРАЖНЕНИЙ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.voltLime,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(
                        '4 ШАГА • 3 СЕТА',
                        style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  ...StockPhotos.exercises.map((ex) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131824),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF263145), width: 1),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            ex['image']!,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(width: 60, height: 60, color: Colors.grey.shade900),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ex['title']!,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                ex['reps']!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.voltLime,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E2536),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 20),
                        ),
                      ],
                    ),
                  )),

                  const SizedBox(height: 28),

                  // 4. Rating Breakdown Card (4.8 ⭐)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131824),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFF263145), width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trainer.rating.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: List.generate(5, (i) => const Icon(
                                Icons.star_rounded,
                                size: 16,
                                color: AppTheme.pastelYellow,
                              )),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${trainer.reviewCount} отзывов',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A2232),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  '«Потрясающий тренер! Поставил правильную технику и зарядил энергией на все 100%!»',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFE2E8F0),
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  '— Даниил Л.',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppTheme.voltLime,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // 5. Price List
                  if (trainer.priceList.isNotEmpty) ...[
                    const Text(
                      'УСЛУГИ И ТАРИФЫ',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.voltLime,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...trainer.priceList.map((p) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF131824),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFF263145), width: 1),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 14),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${p.durationMinutes} мин • Индивидуально',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${p.price.toInt()} ₽',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.voltLime,
                            ),
                          ),
                        ],
                      ),
                    )),
                  ],
                ]),
              ),
            ),
          ],
        ),

        // ── Sticky Bottom Booking Action Bar ──────────────────────────────
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            decoration: BoxDecoration(
              color: const Color(0xFF0C0F17),
              border: const Border(top: BorderSide(color: Color(0xFF222B3D), width: 1.5)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.6),
                  blurRadius: 20,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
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
                    Text(
                      '${trainer.priceList.isNotEmpty ? trainer.priceList.first.price.toInt() : 3500} ₽',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: BrutalistButton(
                    label: 'ЗАПИСАТЬСЯ',
                    icon: Icons.calendar_month_rounded,
                    onPressed: () => context.push('/booking/${trainer.uid}'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;

  const _StatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Color(0xFF94A3B8),
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}

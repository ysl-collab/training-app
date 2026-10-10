import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../services/user_service.dart';
import '../../../core/constants/enums.dart';
import '../../widgets/brutalist_button.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  final Widget child;

  const MainShellScreen({super.key, required this.child});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  int _currentIndex = 0;

  void _showQrOptionsModal(BuildContext context, dynamic user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTrainer = user?.role == UserRole.trainer;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1C1C1E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF38383A) : const Color(0xFFD1D1D6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isTrainer ? 'QR-ДЕЙСТВИЯ ТРЕНЕРА' : 'QR-КОДЫ & СКАНИРОВАНИЕ',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isTrainer
                  ? 'Выберите действие для работы с клиентами:'
                  : 'Выберите действие для посещения клуба или подтверждения записи:',
              style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
            ),
            const SizedBox(height: 24),
            _AppleActionTile(
              icon: Icons.qr_code_scanner_rounded,
              title: isTrainer ? 'Сканировать билет клиента' : 'Сканировать QR-код тренера',
              subtitle: isTrainer
                  ? 'Наведите камеру на QR-билет клиента для отметки визита'
                  : 'Наведите камеру на QR-код для записи или чекина',
              onTap: () {
                Navigator.pop(ctx);
                context.push('/qr-scanner');
              },
            ),
            const SizedBox(height: 12),
            _AppleActionTile(
              icon: isTrainer ? Icons.qr_code_rounded : Icons.badge_outlined,
              title: isTrainer ? 'Мой QR-код для записи' : 'Мой электронный пропуск',
              subtitle: isTrainer
                  ? 'Показать клиентам ваш код для мгновенной записи'
                  : 'Показать персональный QR-код для входа через турникет',
              onTap: () {
                Navigator.pop(ctx);
                if (isTrainer) {
                  context.push('/trainer/qr');
                } else {
                  _showMembershipPassDialog(context, user);
                }
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showMembershipPassDialog(BuildContext context, dynamic user) {
    final uid = user?.uid ?? 'athlete_member';
    final name = user?.name ?? 'Спортсмен';
    final qrData = 'TRAINING_MEMBER:$uid:$name:${DateTime.now().millisecondsSinceEpoch}';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.fitness_center_rounded, color: Colors.black, size: 22),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'ПЕРСОНАЛЬНЫЙ ПРОПУСК В ЗАЛ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF8E8E93),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: QrImageView(
                data: qrData,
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
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded, color: Colors.white, size: 14),
                  SizedBox(width: 6),
                  Text(
                    'АКТИВЕН • ВХОД РАЗРЕШЁН',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            BrutalistButton(
              label: 'ЗАКРЫТЬ',
              onPressed: () => Navigator.pop(ctx),
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final userAsync = ref.watch(currentAppUserProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    _currentIndex = _getIndexFromLocation(location);

    return userAsync.when(
      data: (user) => Scaffold(
        body: widget.child,
        floatingActionButton: FloatingActionButton(
          heroTag: 'qr_scanner_fab',
          onPressed: () => _showQrOptionsModal(context, user),
          backgroundColor: isDark ? Colors.white : Colors.black,
          foregroundColor: isDark ? Colors.black : Colors.white,
          elevation: 4,
          shape: const CircleBorder(),
          child: const Icon(Icons.qr_code_scanner_rounded, size: 26),
        ),
        bottomNavigationBar: _EnergeticNavBar(
          currentIndex: _currentIndex,
          role: user?.role ?? UserRole.client,
          onTap: (index) => _onNavTap(context, index, user?.role ?? UserRole.client),
        ),
      ),
      loading: () => Scaffold(
        body: widget.child,
        bottomNavigationBar: _EnergeticNavBar(
          currentIndex: _currentIndex,
          role: UserRole.client,
          onTap: (index) => _onNavTap(context, index, UserRole.client),
        ),
      ),
      error: (_, __) => Scaffold(
        body: widget.child,
        bottomNavigationBar: _EnergeticNavBar(
          currentIndex: _currentIndex,
          role: UserRole.client,
          onTap: (index) => _onNavTap(context, index, UserRole.client),
        ),
      ),
    );
  }

  int _getIndexFromLocation(String location) {
    if (location.startsWith('/catalog')) return 1;
    if (location.startsWith('/feed')) return 2;
    if (location.startsWith('/bookings')) return 3;
    if (location.startsWith('/settings')) return 4;
    return 0; // /home
  }

  void _onNavTap(BuildContext context, int index, UserRole role) {
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/catalog');
        break;
      case 2:
        context.go('/feed');
        break;
      case 3:
        context.go('/bookings');
        break;
      case 4:
        context.go('/settings');
        break;
    }
  }
}

class _AppleActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _AppleActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isDark ? Colors.black : Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: isDark ? Colors.white : Colors.black, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF8E8E93)),
          ],
        ),
      ),
    );
  }
}

class _EnergeticNavBar extends StatelessWidget {
  final int currentIndex;
  final UserRole role;
  final ValueChanged<int> onTap;

  const _EnergeticNavBar({
    required this.currentIndex,
    required this.role,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.brightnessOf(context) == Brightness.dark;
    final bg = isDark ? const Color(0xFF1C1C1E) : Colors.white;
    final border = isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA);
    const inactive = Color(0xFF8E8E93);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      color: Colors.transparent,
      child: SafeArea(
        top: false,
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: bg.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: border, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavButton(
                index: 0,
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: 'Главная',
                isActive: currentIndex == 0,
                isDark: isDark,
                inactiveColor: inactive,
              ),
              _buildNavButton(
                index: 1,
                icon: Icons.explore_outlined,
                activeIcon: Icons.explore_rounded,
                label: 'Клубы',
                isActive: currentIndex == 1,
                isDark: isDark,
                inactiveColor: inactive,
              ),
              _buildNavButton(
                index: 2,
                icon: Icons.dynamic_feed_outlined,
                activeIcon: Icons.dynamic_feed_rounded,
                label: 'Лента',
                isActive: currentIndex == 2,
                isDark: isDark,
                inactiveColor: inactive,
              ),
              _buildNavButton(
                index: 3,
                icon: Icons.calendar_today_outlined,
                activeIcon: Icons.calendar_month_rounded,
                label: role == UserRole.trainer ? 'Журнал' : 'Записи',
                isActive: currentIndex == 3,
                isDark: isDark,
                inactiveColor: inactive,
              ),
              _buildNavButton(
                index: 4,
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
                label: 'Профиль',
                isActive: currentIndex == 4,
                isDark: isDark,
                inactiveColor: inactive,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavButton({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required bool isActive,
    required bool isDark,
    required Color inactiveColor,
  }) {
    final activeColor = isDark ? Colors.white : Colors.black;

    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              size: 22,
              color: isActive ? activeColor : inactiveColor,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? activeColor : inactiveColor,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

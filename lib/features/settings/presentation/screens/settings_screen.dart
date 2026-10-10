import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../shared/services/user_service.dart';
import '../../../../features/auth/services/auth_service.dart';
import '../../../../shared/services/firestore_seeder.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../shared/widgets/brutalist_text_field.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../../../core/constants/enums.dart';
import '../../../../shared/services/image_upload_service.dart';
import '../../../../shared/services/notification_service.dart';
import '../../../../shared/services/wallet_service.dart';
import '../../../../shared/widgets/app_image.dart';
import '../../../../core/providers/api_providers.dart';
import '../../../../core/api/api_client.dart';


class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _editMode = false;
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  bool _saving = false;
  bool _seeding = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _ageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final userAsync = ref.watch(currentAppUserProvider);

    return userAsync.when(
      data: (user) {
        if (user == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('ПРОФИЛЬ')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.account_circle_outlined, size: 64, color: AppTheme.neonGreen),
                  const SizedBox(height: 16),
                  const Text('Вы не авторизованы'),
                  const SizedBox(height: 24),
                  BrutalistButton(
                    label: 'ВОЙТИ',
                    onPressed: () => context.go('/auth/login'),
                  ),
                ],
              ),
            ),
          );
        }

        if (!_editMode) {
          _nameCtrl.text = user.name;
          _cityCtrl.text = user.city ?? '';
          _phoneCtrl.text = user.phone ?? '';
          _bioCtrl.text = user.bio ?? '';
          _weightCtrl.text = user.weight?.toString() ?? '';
          _heightCtrl.text = user.height?.toString() ?? '';
          _ageCtrl.text = user.age?.toString() ?? '';
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('ПРОФИЛЬ & НАСТРОЙКИ'),
            actions: [
              if (!_editMode)
                IconButton(
                  icon: const Icon(Icons.edit_note_rounded, size: 26),
                  onPressed: () => setState(() => _editMode = true),
                )
              else
                TextButton(
                  onPressed: () => setState(() => _editMode = false),
                  child: const Text('ОТМЕНА', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile header card with energetic style
                _buildProfileHeader(context, theme, user),
                const SizedBox(height: 24),

                // Edit form or Info display
                if (_editMode) ...[
                  _buildEditForm(theme),
                  const SizedBox(height: 24),
                  BrutalistButton(
                    label: 'СОХРАНИТЬ ИЗМЕНЕНИЯ',
                    icon: Icons.check_rounded,
                    onPressed: () => _saveProfile(user.uid),
                    isLoading: _saving,
                    isFullWidth: true,
                  ),
                  const SizedBox(height: 32),
                ] else ...[
                  _buildInfoSection(theme, user),
                  const SizedBox(height: 24),
                ],

                // Quick role switcher for demo & testing
                _buildRoleSwitcher(theme, user),
                const SizedBox(height: 20),

                // Theme & Appearance
                _buildSection(
                  theme,
                  'ВНЕШНИЙ ВИД',
                  [
                    _SettingsTile(
                      icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                      title: isDark ? 'Тёмная тема (Cyber Obsidian)' : 'Светлая тема',
                      trailing: Switch(
                        value: isDark,
                        onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
                        activeTrackColor: AppTheme.voltLime.withValues(alpha: 0.5),
                        activeThumbColor: AppTheme.voltLime,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Wallet & Payments
                _buildSection(
                  theme,
                  'ФИНАНСЫ И КОШЕЛЁК',
                  [
                    _SettingsTile(
                      icon: Icons.account_balance_wallet_rounded,
                      title: 'Кошелёк МоиТренировки',
                      value: '${ref.watch(walletProvider).balance.toInt()} ₽',
                      onTap: () => context.push('/wallet'),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Community & Services
                _buildSection(
                  theme,
                  'СООБЩЕСТВО И СЕРВИСЫ',
                  [
                    _SettingsTile(
                      icon: Icons.dynamic_feed_rounded,
                      title: 'Лента новостей сообщества',
                      onTap: () => context.push('/feed'),
                    ),
                    _SettingsTile(
                      icon: Icons.restaurant_menu_rounded,
                      title: 'Мои рецепты и дневник КБЖУ',
                      onTap: () => context.go('/health'),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Notifications
                _buildSection(
                  theme,
                  'УВЕДОМЛЕНИЯ И НАПОМИНАНИЯ',
                  [
                    _SettingsTile(
                      icon: Icons.notifications_active_rounded,
                      title: 'Проверить Push-уведомление',
                      onTap: () async {
                        await ref.read(notificationServiceProvider).showInstantNotification(
                          title: '🏋️ МоиТренировки',
                          body: 'Тестовое уведомление работает отлично! До тренировки остался 1 час.',
                        );
                        if (context.mounted) {
                          BrutalistSnackbar.show(context, 'Push-уведомление отправлено!', isSuccess: true);
                        }
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Database Management (Firestore Seeding)
                _buildSection(
                  theme,
                  'БАЗА ДАННЫХ FIRESTORE',
                  [
                    ListTile(
                      leading: const Icon(Icons.cloud_sync_rounded, color: AppTheme.electricCyan),
                      title: const Text('Инициализировать / Обновить БД', style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('Заполнить клубами, тренерами, слотами и услугами'),
                      trailing: _seeding
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: _seedDatabase,
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Laravel 11 REST API Section
                _buildSection(
                  theme,
                  'LARAVEL REST API v1',
                  [
                    ListTile(
                      leading: const Icon(Icons.dns_rounded, color: AppTheme.neonGreen),
                      title: const Text('Сервер API & Sanctum Auth', style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: const Text('Настройка Base URL и проверка подключения'),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: _showApiServerDialog,
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Role specific sections
                if (user.role == UserRole.admin)
                  _buildSection(theme, 'ПАНЕЛЬ АДМИНИСТРАТОРА', [
                    _SettingsTile(
                      icon: Icons.business_center_rounded,
                      title: 'Управление клубами и филиалами',
                      onTap: () => context.push('/admin/clubs'),
                    ),
                  ]),

                if (user.role == UserRole.trainer)
                  _buildSection(theme, 'КАБИНЕТ ТРЕНЕРА', [
                    _SettingsTile(
                      icon: Icons.calendar_month_rounded,
                      title: 'Моё расписание и слоты',
                      onTap: () => context.push('/trainer/schedule'),
                    ),
                    _SettingsTile(
                      icon: Icons.payments_rounded,
                      title: 'Прайс-лист услуг',
                      onTap: () => context.push('/trainer/pricelist'),
                    ),
                    _SettingsTile(
                      icon: Icons.qr_code_2_rounded,
                      title: 'Мой персональный QR-код',
                      onTap: () => context.push('/trainer/qr'),
                    ),
                  ]),

                const SizedBox(height: 20),

                // Account settings
                _buildSection(theme, 'БЕЗОПАСНОСТЬ И АККАУНТ', [
                  _SettingsTile(
                    icon: Icons.lock_reset_rounded,
                    title: 'Сбросить пароль',
                    onTap: () => _showChangePassword(user.email),
                  ),
                  _SettingsTile(
                    icon: Icons.logout_rounded,
                    title: 'Выйти из аккаунта',
                    onTap: () => _logout(),
                  ),
                  _SettingsTile(
                    icon: Icons.delete_forever_rounded,
                    title: 'Удалить аккаунт',
                    onTap: () => _deleteAccount(),
                    isDestructive: true,
                  ),
                ]),

                const SizedBox(height: 36),

                Center(
                  child: Column(
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.neonGreen, shape: BoxShape.circle)),
                          const SizedBox(width: 8),
                          Text('TRAINBOOK v2.0 • ENERGETIC EDITION', style: theme.textTheme.labelSmall),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('Firebase Cloud Firestore Connected', style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
                    ],
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator(color: AppTheme.neonGreen))),
      error: (e, _) => Scaffold(body: Center(child: Text('Ошибка: $e'))),
    );
  }

  Widget _buildProfileHeader(BuildContext context, ThemeData theme, dynamic user) {
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: isDark ? AppTheme.darkCardGradient : AppTheme.lightCardGradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? const Color(0xFF2A374F) : const Color(0xFFE2E8F0),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar with camera badge
          GestureDetector(
            onTap: _showPhotoSourceDialog,
            child: Stack(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.neonGreen.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(3),
                  child: AppAvatar(
                    photoUrl: user.photoUrl,
                    name: user.name,
                    radius: 36,
                  ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: AppTheme.neonGreen,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt_rounded, color: Colors.black, size: 16),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.neonGreen.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    user.role.label.toUpperCase(),
                    style: const TextStyle(
                      color: AppTheme.neonGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildRoleSwitcher(ThemeData theme, dynamic user) {
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131824) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDark ? const Color(0xFF2A374F) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.swap_horiz_rounded, color: AppTheme.flameOrange, size: 20),
              const SizedBox(width: 8),
              Text(
                'ПЕРЕКЛЮЧЕНИЕ РОЛИ (ДЕМО-РЕЖИМ)',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: UserRole.values.map((role) {
              final isCurrent = user.role == role;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () async {
                      if (!isCurrent) {
                        await ref.read(userServiceProvider).updateUser(user.uid, {'role': role.name});
                        if (mounted) {
                          BrutalistSnackbar.show(context, 'Роль переключена на: ${role.label}', isSuccess: true);
                        }
                      }
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? AppTheme.neonGreen
                            : (isDark ? const Color(0xFF1E2433) : const Color(0xFFF1F5F9)),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isCurrent ? AppTheme.neonGreen : Colors.transparent,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          role.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isCurrent ? Colors.black : (isDark ? Colors.white70 : Colors.black87),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(ThemeData theme, dynamic user) {
    final items = <(IconData, String, String?)>[
      (Icons.location_on_rounded, 'Город', user.city),
      (Icons.phone_rounded, 'Телефон', user.phone),
      if (user.weight != null)
        (Icons.monitor_weight_rounded, 'Вес', '${user.weight} кг'),
      if (user.height != null)
        (Icons.height_rounded, 'Рост', '${user.height} см'),
      if (user.age != null)
        (Icons.cake_rounded, 'Возраст', '${user.age} лет'),
      if (user.bio != null && user.bio!.isNotEmpty)
        (Icons.info_outline_rounded, 'О себе', user.bio),
    ];

    return _buildSection(
      theme,
      'ЛИЧНАЯ ИНФОРМАЦИЯ',
      items
          .where((i) => i.$3 != null && i.$3!.isNotEmpty)
          .map((i) => _SettingsTile(icon: i.$1, title: i.$2, value: i.$3))
          .toList(),
    );
  }

  Widget _buildEditForm(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('РЕДАКТИРОВАНИЕ ПРОФИЛЯ', style: theme.textTheme.labelLarge),
        const SizedBox(height: 16),
        BrutalistTextField(controller: _nameCtrl, label: 'ИМЯ'),
        const SizedBox(height: 12),
        BrutalistTextField(controller: _cityCtrl, label: 'ГОРОД'),
        const SizedBox(height: 12),
        BrutalistTextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, label: 'ТЕЛЕФОН'),
        const SizedBox(height: 12),
        BrutalistTextField(controller: _bioCtrl, maxLines: 3, label: 'О СЕБЕ'),
        const SizedBox(height: 16),
        Text('ФИЗИЧЕСКИЕ ПАРАМЕТРЫ', style: theme.textTheme.labelMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: BrutalistTextField(controller: _weightCtrl, keyboardType: TextInputType.number, label: 'ВЕС (кг)')),
            const SizedBox(width: 10),
            Expanded(child: BrutalistTextField(controller: _heightCtrl, keyboardType: TextInputType.number, label: 'РОСТ (см)')),
            const SizedBox(width: 10),
            Expanded(child: BrutalistTextField(controller: _ageCtrl, keyboardType: TextInputType.number, label: 'ВОЗРАСТ')),
          ],
        ),
      ],
    );
  }

  Widget _buildSection(ThemeData theme, String title, List<Widget> items) {
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF131824) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isDark ? const Color(0xFF2A374F) : const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: items.asMap().entries.map((e) {
              return Column(
                children: [
                  e.value,
                  if (e.key < items.length - 1) const Divider(height: 0),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  void _showPhotoSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ИЗМЕНИТЬ ФОТОГРАФИЮ',
                style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text('Выберите источник для нового фото профиля:'),
              const SizedBox(height: 20),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.neonGreen.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.camera_alt_rounded, color: AppTheme.neonGreen),
                ),
                title: const Text('Сделать снимок (Камера)', style: TextStyle(fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
              const Divider(),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.electricCyan.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.photo_library_rounded, color: AppTheme.electricCyan),
                ),
                title: const Text('Выбрать из галереи', style: TextStyle(fontWeight: FontWeight.bold)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final user = ref.read(currentAppUserProvider).value;
      if (user == null) return;

      final uploaded = await ref.read(imageUploadServiceProvider).pickAndProcessImage(
        source: source,
        storagePath: 'avatars/${user.uid}.jpg',
      );

      if (uploaded != null) {
        await ref.read(userServiceProvider).updateUser(user.uid, {'photoUrl': uploaded});
        if (mounted) BrutalistSnackbar.show(context, 'Фото профиля обновлено!', isSuccess: true);
      }
    } catch (e) {
      if (mounted) BrutalistSnackbar.show(context, 'Ошибка: $e', isError: true);
    }
  }

  Future<void> _seedDatabase() async {
    setState(() => _seeding = true);
    try {
      await ref.read(firestoreSeederProvider).seedDatabase(force: true);
      if (mounted) {
        BrutalistSnackbar.show(context, 'База данных Firestore успешно заполнена клубами и тренерами!', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        BrutalistSnackbar.show(context, 'Ошибка инициализации: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }

  Future<void> _saveProfile(String uid) async {
    setState(() => _saving = true);
    try {
      await ref.read(userServiceProvider).updateUser(uid, {
        'name': _nameCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'bio': _bioCtrl.text.trim(),
        'weight': double.tryParse(_weightCtrl.text),
        'height': double.tryParse(_heightCtrl.text),
        'age': int.tryParse(_ageCtrl.text),
      });
      if (mounted) {
        setState(() => _editMode = false);
        BrutalistSnackbar.show(context, 'Профиль сохранён', isSuccess: true);
      }
    } catch (e) {
      if (mounted) BrutalistSnackbar.show(context, 'Ошибка: $e', isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ВЫЙТИ ИЗ АККАУНТА?'),
        content: const Text('Вы сможете войти снова с вашим email или через Google.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ОТМЕНА')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ВЫЙТИ')),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authServiceProvider).signOut();
      if (mounted) context.go('/auth/login');
    }
  }

  Future<void> _deleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('УДАЛИТЬ АККАУНТ?'),
        content: const Text('Это действие необратимо. Все бронирования и данные будут удалены.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ОТМЕНА')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.flameOrange),
            child: const Text('УДАЛИТЬ'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(authServiceProvider).deleteAccount();
      if (mounted) context.go('/auth/login');
    }
  }

  void _showChangePassword(String email) async {
    try {
      await ref.read(authServiceProvider).resetPassword(email);
      if (mounted) BrutalistSnackbar.show(context, 'Инструкция по смене пароля отправлена на $email', isSuccess: true);
    } catch (e) {
      if (mounted) BrutalistSnackbar.show(context, 'Ошибка: $e', isError: true);
    }
  }

  void _showApiServerDialog() async {
    final apiClient = ref.read(apiClientProvider);
    final storage = ref.read(secureStorageProvider);
    final currentUrl = apiClient.dio.options.baseUrl;
    final token = await storage.getToken();
    final urlCtrl = TextEditingController(text: currentUrl);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          bool testing = false;
          String? testResult;

          return AlertDialog(
            backgroundColor: const Color(0xFF131824),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
              side: const BorderSide(color: Color(0xFF2A374F)),
            ),
            title: const Row(
              children: [
                Icon(Icons.dns_rounded, color: AppTheme.neonGreen),
                SizedBox(width: 10),
                Text('LARAVEL 11 API', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'BASE URL API СЕРВЕРА:',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: urlCtrl,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFF1E2433),
                      hintText: 'https://api.domain.com/api/v1',
                      hintStyle: const TextStyle(color: Color(0xFF64748B)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ActionChip(
                        label: const Text('Android 10.0.2.2', style: TextStyle(fontSize: 10)),
                        onPressed: () => setDialogState(() => urlCtrl.text = 'http://10.0.2.2:8000/api/v1'),
                      ),
                      ActionChip(
                        label: const Text('Localhost 8000', style: TextStyle(fontSize: 10)),
                        onPressed: () => setDialogState(() => urlCtrl.text = 'http://localhost:8000/api/v1'),
                      ),
                      ActionChip(
                        avatar: testing ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.speed_rounded, size: 14),
                        label: const Text('Проверить связь', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                        onPressed: testing
                            ? null
                            : () async {
                                setDialogState(() {
                                  testing = true;
                                  testResult = 'Отправка GET-запроса...';
                                });
                                try {
                                  final testClient = ApiClient(storage: storage, baseUrl: urlCtrl.text.trim());
                                  final stopwatch = Stopwatch()..start();
                                  final res = await testClient.get('/clubs');
                                  stopwatch.stop();
                                  setDialogState(() {
                                    testing = false;
                                    testResult = 'OK (Статус ${res.statusCode}, ${stopwatch.elapsedMilliseconds} ms)\nДанные получены: ${res.data != null}';
                                  });
                                } catch (e) {
                                  setDialogState(() {
                                    testing = false;
                                    testResult = 'Ошибка: $e';
                                  });
                                }
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E2433),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              token != null ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                              size: 16,
                              color: token != null ? AppTheme.neonGreen : AppTheme.flameOrange,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              token != null ? 'Sanctum Token активен' : 'Токен отсутствует (Гость)',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: token != null ? AppTheme.neonGreen : AppTheme.flameOrange,
                              ),
                            ),
                          ],
                        ),
                        if (token != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Bearer ${token.substring(0, token.length > 18 ? 18 : token.length)}...',
                            style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontFamily: 'monospace'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (testResult != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: testResult!.startsWith('OK')
                            ? AppTheme.neonGreen.withValues(alpha: 0.15)
                            : AppTheme.flameOrange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        testResult!,
                        style: TextStyle(
                          fontSize: 11,
                          color: testResult!.startsWith('OK') ? AppTheme.neonGreen : AppTheme.flameOrange,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('ЗАКРЫТЬ'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final newUrl = urlCtrl.text.trim();
                  if (newUrl.isNotEmpty) {
                    apiClient.updateBaseUrl(newUrl);
                    await storage.saveBaseUrl(newUrl);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      BrutalistSnackbar.show(context, 'Base URL обновлён: $newUrl', isSuccess: true);
                    }
                  }
                },
                child: const Text('СОХРАНИТЬ'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool isDestructive;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.value,
    this.trailing,
    this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isDestructive ? AppTheme.flameOrange : null;

    return ListTile(
      leading: Icon(icon, size: 22, color: color ?? AppTheme.neonGreen),
      title: Text(
        title,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: trailing ??
          (value != null
              ? Text(value!, style: theme.textTheme.titleSmall?.copyWith(color: AppTheme.neonGreen))
              : (onTap != null ? const Icon(Icons.arrow_forward_ios_rounded, size: 14) : null)),
      onTap: onTap,
    );
  }
}

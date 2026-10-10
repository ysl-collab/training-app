import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/auth_service.dart';
import '../../../../core/constants/enums.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../shared/widgets/brutalist_text_field.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();

  // Strict binary choice: Client or Trainer only
  UserRole _selectedRole = UserRole.client;
  bool _loading = false;
  bool _googleLoading = false;
  bool _obscurePass = true;
  int _step = 0; // 0 = role selection, 1 = credentials

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      await ref.read(authServiceProvider).register(
            email: _emailCtrl.text.trim(),
            password: _passCtrl.text,
            name: _nameCtrl.text.trim(),
            role: _selectedRole,
            phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
            city: _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
          );
      if (mounted) context.go('/home');
    } catch (e) {
      if (mounted) {
        BrutalistSnackbar.show(context, _parseError(e.toString()), isError: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _registerWithGoogle() async {
    setState(() => _googleLoading = true);
    try {
      final user = await ref.read(authServiceProvider).signInWithGoogle(
            defaultRole: _selectedRole,
            city: _cityCtrl.text.trim().isNotEmpty ? _cityCtrl.text.trim() : null,
          );
      if (user != null && mounted) {
        BrutalistSnackbar.show(context, 'Добро пожаловать, ${user.name}!', isSuccess: true);
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        BrutalistSnackbar.show(context, 'Ошибка регистрации через Google: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  String _parseError(String error) {
    if (error.contains('email') && (error.contains('already') || error.contains('unique') || error.contains('используется'))) {
      return 'Этот Email уже зарегистрирован в системе';
    }
    if (error.contains('weak-password') || error.contains('min:8') || error.contains('минимум')) {
      return 'Пароль должен содержать минимум 8 символов';
    }
    if (error.contains('invalid-email') || error.contains('email format')) {
      return 'Некорректный формат email';
    }
    if (error.contains('SocketException') || error.contains('connectTimeout')) {
      return 'Ошибка подключения к серверу http://185.250.44.6/';
    }
    final clean = error.replaceAll('ApiException:', '').replaceAll('Exception:', '').trim();
    if (clean.isNotEmpty && clean.length < 90) return clean;
    return 'Ошибка регистрации. Проверьте данные и попробуйте снова.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('РЕГИСТРАЦИЯ'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (_step > 0) {
              setState(() => _step--);
            } else {
              context.pop();
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: _step == 0 ? _buildRoleStep() : _buildCredentialsStep(),
        ),
      ),
    );
  }

  Widget _buildRoleStep() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final roles = [
      (
        role: UserRole.client,
        title: 'КЛИЕНТ (СПОРТСМЕН)',
        icon: Icons.fitness_center_rounded,
        description: 'Запись к лучшим тренерам, оплата абонементов и тренировок из кошелька, персональный QR-пропуск в залы и персональный дневник КБЖУ.',
      ),
      (
        role: UserRole.trainer,
        title: 'ТРЕНЕР (НАСТАВНИК)',
        icon: Icons.sports_rounded,
        description: 'Формирование персонального расписания и свободных слотов, приём клиентов, сканирование билетов, установка цен и статистика посещений.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.badge_outlined, size: 14, color: isDark ? Colors.white : Colors.black),
              const SizedBox(width: 8),
              Text(
                'ШАГ 1 ИЗ 2 • ТИП АККАУНТА',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),
        Text(
          'ВЫБЕРИТЕ РОЛЬ',
          style: theme.textTheme.displayMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
          ),
        ),

        const SizedBox(height: 6),
        Text(
          'Строгий выбор типа аккаунта: вы можете зарегистрироваться как спортсмен или как сертифицированный тренер.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: const Color(0xFF8E8E93),
          ),
        ),

        const SizedBox(height: 28),

        // Apple-style role cards
        ...roles.map((item) {
          final isSelected = _selectedRole == item.role;

          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: GestureDetector(
              onTap: () => setState(() => _selectedRole = item.role),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark ? Colors.white : Colors.black)
                      : (isDark ? const Color(0xFF1C1C1E) : Colors.white),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isSelected
                        ? (isDark ? Colors.white : Colors.black)
                        : (isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA)),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? (isDark ? Colors.black : Colors.white)
                            : (isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7)),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          item.icon,
                          size: 24,
                          color: isSelected
                              ? (isDark ? Colors.white : Colors.black)
                              : (isDark ? Colors.white : Colors.black),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                item.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: isSelected
                                      ? (isDark ? Colors.black : Colors.white)
                                      : (isDark ? Colors.white : Colors.black),
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                color: isSelected
                                    ? (isDark ? Colors.black : Colors.white)
                                    : const Color(0xFF8E8E93),
                                size: 22,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item.description,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: isSelected
                                  ? (isDark ? const Color(0xFF3A3A3C) : const Color(0xFFD1D1D6))
                                  : const Color(0xFF8E8E93),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 24),

        BrutalistButton(
          label: 'ПРОДОЛЖИТЬ',
          icon: Icons.arrow_forward_rounded,
          onPressed: () => setState(() => _step = 1),
          isFullWidth: true,
          height: 54,
        ),
      ],
    );
  }

  Widget _buildCredentialsStep() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final roleLabel = _selectedRole == UserRole.trainer ? 'ТРЕНЕР' : 'КЛИЕНТ';

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _selectedRole == UserRole.trainer ? Icons.sports_rounded : Icons.fitness_center_rounded,
                  size: 14,
                  color: isDark ? Colors.white : Colors.black,
                ),
                const SizedBox(width: 8),
                Text(
                  'ШАГ 2 ИЗ 2 • РЕГИСТРАЦИЯ: $roleLabel',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text(
            'ДАННЫЕ ПРОФИЛЯ',
            style: theme.textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Заполните контактную информацию для входа в систему',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF8E8E93),
            ),
          ),

          const SizedBox(height: 28),

          // Google Sign-In Option
          BrutalistButton(
            label: 'РЕГИСТРАЦИЯ ЧЕРЕЗ GOOGLE',
            onPressed: _registerWithGoogle,
            isLoading: _googleLoading,
            isSecondary: true,
            isFullWidth: true,
            prefixWidget: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Image.network(
                'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/768px-Google_%22G%22_logo.svg.png',
                width: 16,
                height: 16,
                errorBuilder: (_, __, ___) => const Icon(Icons.g_mobiledata_rounded, color: Colors.black, size: 16),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Divider
          const Row(
            children: [
              Expanded(child: Divider()),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'ИЛИ ЧЕРЕЗ EMAIL',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.2,
                    color: Color(0xFF8E8E93),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(child: Divider()),
            ],
          ),

          const SizedBox(height: 24),

          BrutalistTextField(
            controller: _nameCtrl,
            label: 'ИМЯ И ФАМИЛИЯ',
            hint: 'Александр Иванов',
            prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Введите ваше имя';
              if (v.trim().length < 2) return 'Слишком короткое имя';
              return null;
            },
          ),

          const SizedBox(height: 14),

          BrutalistTextField(
            controller: _emailCtrl,
            label: 'EMAIL',
            hint: 'athlete@fitness.com',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(Icons.email_outlined, size: 20),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Введите email';
              if (!v.contains('@')) return 'Некорректный email';
              return null;
            },
          ),

          const SizedBox(height: 14),

          BrutalistTextField(
            controller: _passCtrl,
            label: 'ПАРОЛЬ',
            hint: '••••••••',
            obscureText: _obscurePass,
            prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
            suffixIcon: IconButton(
              icon: Icon(_obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              onPressed: () => setState(() => _obscurePass = !_obscurePass),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Введите пароль';
              if (v.length < 8) return 'Минимум 8 символов';
              return null;
            },
          ),

          const SizedBox(height: 14),

          BrutalistTextField(
            controller: _phoneCtrl,
            label: 'ТЕЛЕФОН (НЕОБЯЗАТЕЛЬНО)',
            hint: '+7 (999) 000-00-00',
            prefixIcon: const Icon(Icons.phone_outlined, size: 20),
            keyboardType: TextInputType.phone,
          ),

          const SizedBox(height: 14),

          BrutalistTextField(
            controller: _cityCtrl,
            label: 'ГОРОД (НЕОБЯЗАТЕЛЬНО)',
            hint: 'Москва',
            prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
            keyboardType: TextInputType.text,
          ),

          const SizedBox(height: 28),

          BrutalistButton(
            label: 'СОЗДАТЬ АККАУНТ',
            onPressed: _register,
            isLoading: _loading,
            isFullWidth: true,
            icon: Icons.check_circle_outline_rounded,
            height: 54,
          ),

          const SizedBox(height: 20),

          Center(
            child: TextButton(
              onPressed: () => context.go('/auth/login'),
              child: const Text(
                'УЖЕ ЕСТЬ АККАУНТ? ВОЙТИ',
                style: TextStyle(
                  color: Color(0xFF8E8E93),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/auth_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../shared/widgets/brutalist_text_field.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../../../core/widgets/my_trainings_logo.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;
  bool _obscurePass = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      await ref.read(authServiceProvider).signIn(_emailCtrl.text, _passCtrl.text);
      if (mounted) context.go('/home');
    } catch (e) {
      if (mounted) {
        BrutalistSnackbar.show(context, _parseError(e.toString()), isError: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() => _googleLoading = true);
    try {
      final user = await ref.read(authServiceProvider).signInWithGoogle();
      if (user != null && mounted) {
        BrutalistSnackbar.show(context, 'Добро пожаловать, ${user.name}!', isSuccess: true);
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        BrutalistSnackbar.show(context, 'Ошибка входа через Google: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  String _parseError(String error) {
    if (error.contains('Неверный email') || error.contains('wrong-password') || error.contains('invalid-credential') || error.contains('401')) {
      return 'Неверный email или пароль';
    }
    if (error.contains('user-not-found') || error.contains('404')) return 'Пользователь не найден';
    if (error.contains('invalid-email')) return 'Некорректный email';
    if (error.contains('too-many-requests') || error.contains('429')) return 'Слишком много попыток. Подождите';
    if (error.contains('SocketException') || error.contains('connectTimeout')) return 'Ошибка подключения к серверу http://185.250.44.6/';
    final clean = error.replaceAll('ApiException:', '').replaceAll('Exception:', '').trim();
    if (clean.isNotEmpty && clean.length < 80) return clean;
    return 'Ошибка входа. Проверьте данные и попробуйте снова.';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // Energetic Logo / Badge
              const MyTrainingsLogo(
                size: 42,
                isHorizontal: true,
                showSubtitle: true,
              ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.1, end: 0),

              const SizedBox(height: 36),

              // Header
              Text(
                'ЭНЕРГИЯ\nИ РЕЗУЛЬТАТ',
                style: theme.textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                  letterSpacing: -0.5,
                ),
              ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.05, end: 0),

              const SizedBox(height: 8),

              Text(
                'Войдите в аккаунт для записи на тренировки',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ).animate(delay: 100.ms).fadeIn(duration: 400.ms),

              const SizedBox(height: 32),

              // Google Sign-In Prominent Button
              BrutalistButton(
                label: 'ВОЙТИ ЧЕРЕЗ GOOGLE',
                onPressed: _loginWithGoogle,
                isLoading: _googleLoading,
                isSecondary: true,
                isFullWidth: true,
                prefixWidget: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Image.network(
                    'https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/768px-Google_%22G%22_logo.svg.png',
                    width: 18,
                    height: 18,
                    errorBuilder: (_, __, ___) => const Icon(Icons.g_mobiledata_rounded, color: Colors.blue, size: 18),
                  ),
                ),
              ).animate(delay: 150.ms).fadeIn(duration: 400.ms).scale(begin: const Offset(0.98, 0.98), end: const Offset(1, 1)),

              const SizedBox(height: 24),

              // Divider
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'ИЛИ ЧЕРЕЗ EMAIL',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isDark ? Colors.white54 : Colors.black54,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ).animate(delay: 200.ms).fadeIn(),

              const SizedBox(height: 24),

              // Form
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    BrutalistTextField(
                      controller: _emailCtrl,
                      label: 'EMAIL',
                      hint: 'example@fitness.com',
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: const Icon(Icons.email_outlined, size: 20),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Введите email';
                        if (!v.contains('@')) return 'Некорректный email';
                        return null;
                      },
                    ).animate(delay: 250.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),

                    const SizedBox(height: 16),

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
                        if (v.length < 6) return 'Минимум 6 символов';
                        return null;
                      },
                    ).animate(delay: 300.ms).fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),

                    const SizedBox(height: 8),

                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _showForgotPassword,
                        child: Text(
                          'Забыли пароль?',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppTheme.electricCyan,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Login button with vibrant energy gradient
                    BrutalistButton(
                      label: 'ВОЙТИ В СИСТЕМУ',
                      onPressed: _login,
                      isLoading: _loading,
                      isFullWidth: true,
                      icon: Icons.arrow_forward_rounded,
                    ).animate(delay: 350.ms).fadeIn(duration: 400.ms),

                    const SizedBox(height: 20),

                    // Register button
                    BrutalistButton(
                      label: 'СОЗДАТЬ НОВЫЙ АККАУНТ',
                      onPressed: () => context.push('/auth/register'),
                      isOutlined: true,
                      isFullWidth: true,
                    ).animate(delay: 400.ms).fadeIn(duration: 400.ms),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.neonGreen, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text(
                      'TRAINBOOK 2.0 • ЭНЕРГИЯ СПОРТА',
                      style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1),
                    ),
                  ],
                ),
              ).animate(delay: 500.ms).fadeIn(),
            ],
          ),
        ),
      ),
    );
  }

  void _showForgotPassword() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('СБРОС ПАРОЛЯ'),
        content: BrutalistTextField(
          controller: ctrl,
          label: 'EMAIL',
          keyboardType: TextInputType.emailAddress,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ОТМЕНА'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.isNotEmpty) {
                try {
                  await ref.read(authServiceProvider).resetPassword(ctrl.text);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    if (context.mounted) {
                      BrutalistSnackbar.show(context, 'Инструкция отправлена на ${ctrl.text}', isSuccess: true);
                    }
                  }
                } catch (e) {
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              }
            },
            child: const Text('ОТПРАВИТЬ'),
          ),
        ],
      ),
    );
  }
}

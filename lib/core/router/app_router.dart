import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/catalog/presentation/screens/catalog_screen.dart';
import '../../features/catalog/presentation/screens/club_profile_screen.dart';
import '../../features/trainer/presentation/screens/trainer_profile_screen.dart';
import '../../features/trainer/presentation/screens/trainer_schedule_screen.dart';
import '../../features/trainer/presentation/screens/trainer_attendance_screen.dart';
import '../../features/trainer/presentation/screens/trainer_qr_screen.dart';
import '../../features/trainer/presentation/screens/trainer_pricelist_screen.dart';
import '../../features/client/presentation/screens/booking_screen.dart';
import '../../features/client/presentation/screens/bookings_list_screen.dart';
import '../../features/client/presentation/screens/qr_scanner_screen.dart';
import '../../features/health/presentation/screens/health_screen.dart';
import '../../features/admin/presentation/screens/admin_clubs_screen.dart';
import '../../features/admin/presentation/screens/club_edit_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/wallet/presentation/screens/wallet_screen.dart';
import '../../features/feed/presentation/screens/feed_screen.dart';
import '../../features/recipes/presentation/screens/create_recipe_screen.dart';
import '../../shared/services/user_service.dart';
import '../constants/enums.dart';
import '../../shared/presentation/screens/main_shell_screen.dart';
import '../providers/auth_provider.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final isLoggedIn = authState.value != null;
      final isAuthRoute = state.matchedLocation.startsWith('/auth') ||
          state.matchedLocation == '/splash';

      if (!isLoggedIn && !isAuthRoute) return '/auth/login';
      if (isLoggedIn && isAuthRoute && state.matchedLocation != '/splash') {
        return '/home';
      }

      // Role-Based Access Control (RBAC)
      final user = ref.read(currentAppUserProvider).value;
      if (user != null) {
        if (state.matchedLocation.startsWith('/admin') && user.role != UserRole.admin) {
          return '/home';
        }
        if ((state.matchedLocation == '/trainer/schedule' ||
             state.matchedLocation == '/trainer/attendance' ||
             state.matchedLocation == '/trainer/pricelist' ||
             state.matchedLocation == '/trainer/qr') &&
            user.role != UserRole.trainer && user.role != UserRole.admin) {
          return '/home';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // ── Auth ───────────────────────────────────────────────────────
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // ── Main Shell (bottom nav) ────────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => MainShellScreen(child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/catalog',
            builder: (context, state) => const CatalogScreen(),
            routes: [
              GoRoute(
                path: 'club/:clubId',
                builder: (context, state) => ClubProfileScreen(
                  clubId: state.pathParameters['clubId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/health',
            builder: (context, state) => const HealthScreen(),
          ),
          GoRoute(
            path: '/bookings',
            builder: (context, state) => const BookingsListScreen(),
          ),
          GoRoute(
            path: '/feed',
            builder: (context, state) => const FeedScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),

      // ── Wallet ─────────────────────────────────────────────────────
      GoRoute(
        path: '/wallet',
        builder: (context, state) => const WalletScreen(),
      ),

      // ── Recipes ────────────────────────────────────────────────────
      GoRoute(
        path: '/recipes/create',
        builder: (context, state) => const CreateRecipeScreen(),
      ),

      // ── Trainer routes (static routes must precede :trainerId) ─────
      GoRoute(
        path: '/trainer/schedule',
        builder: (context, state) => const TrainerScheduleScreen(),
      ),
      GoRoute(
        path: '/trainer/attendance',
        builder: (context, state) => const TrainerAttendanceScreen(),
      ),
      GoRoute(
        path: '/trainer/qr',
        builder: (context, state) => const TrainerQrScreen(),
      ),
      GoRoute(
        path: '/trainer/pricelist',
        builder: (context, state) => const TrainerPricelistScreen(),
      ),
      GoRoute(
        path: '/trainer/:trainerId',
        builder: (context, state) => TrainerProfileScreen(
          trainerId: state.pathParameters['trainerId']!,
        ),
      ),

      // ── Booking ────────────────────────────────────────────────────
      GoRoute(
        path: '/booking/:trainerId',
        builder: (context, state) => BookingScreen(
          trainerId: state.pathParameters['trainerId']!,
        ),
      ),

      // ── QR Scanner ────────────────────────────────────────────────
      GoRoute(
        path: '/qr-scanner',
        builder: (context, state) => const QrScannerScreen(),
      ),

      // ── Admin routes ───────────────────────────────────────────────
      GoRoute(
        path: '/admin/clubs',
        builder: (context, state) => const AdminClubsScreen(),
      ),
      GoRoute(
        path: '/admin/clubs/new',
        builder: (context, state) => const ClubEditScreen(),
      ),
      GoRoute(
        path: '/admin/clubs/:clubId/edit',
        builder: (context, state) => ClubEditScreen(
          clubId: state.pathParameters['clubId'],
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('404', style: TextStyle(fontSize: 72, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text('Page not found: ${state.matchedLocation}'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/home'),
              child: const Text('GO HOME'),
            ),
          ],
        ),
      ),
    ),
  );
});

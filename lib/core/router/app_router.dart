import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/app_user.dart';
import '../../services/auth_service.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/auth/presentation/role_selection_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/booking/presentation/customer_home_screen.dart';
import '../../features/booking/presentation/create_booking_screen.dart';
import '../../features/booking/presentation/track_booking_screen.dart';
import '../../features/driver/presentation/driver_home_screen.dart';
import '../../features/driver/presentation/driver_jobs_screen.dart';
import '../../features/driver/presentation/driver_verification_screen.dart';
import '../../features/admin/presentation/admin_driver_approval_screen.dart';

class StartupGateScreen extends StatefulWidget {
  const StartupGateScreen({super.key});

  @override
  State<StartupGateScreen> createState() => _StartupGateScreenState();
}

class _StartupGateScreenState extends State<StartupGateScreen> {
  @override
  void initState() {
    super.initState();
    _resolveInitialRoute();
  }

  Future<void> _resolveInitialRoute() async {
    final prefs = await SharedPreferences.getInstance();
    final onboardingDone = prefs.getBool('onboarding_complete') ?? false;

    if (!mounted) return;
    if (!onboardingDone) {
      context.go('/onboarding');
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      context.go('/role-select');
      return;
    }

    final profile = await AuthService().getUserProfile(currentUser.uid);
    if (!mounted) return;

    if (profile?.role == UserRole.driver) {
      context.go('/driver-home');
    } else {
      context.go('/customer-home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) async {
    final loggedInUser = FirebaseAuth.instance.currentUser;
    final path = state.uri.path;

    const protectedRoutes = [
      '/customer-home',
      '/driver-home',
      '/profile',
      '/driver-verification',
      '/admin-approvals',
      '/create-booking',
      '/driver-jobs',
    ];

    final isProtectedRoute = protectedRoutes.contains(path) ||
        path.startsWith('/track-booking/');
    if (isProtectedRoute && loggedInUser == null) {
      return '/role-select';
    }

    if (path == '/admin-approvals' && loggedInUser != null) {
      final profile = await AuthService().getUserProfile(loggedInUser.uid);
      if (profile == null || !profile.isAdmin) {
        return '/driver-home';
      }
    }

    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const StartupGateScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/role-select',
      builder: (context, state) => const RoleSelectionScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/register',
      builder: (context, state) {
        final role = state.extra as UserRole? ?? UserRole.customer;
        return RegisterScreen(initialRole: role);
      },
    ),
    GoRoute(
      path: '/customer-home',
      builder: (context, state) => const CustomerHomeScreen(),
    ),
    GoRoute(
      path: '/create-booking',
      builder: (context, state) => const CreateBookingScreen(),
    ),
    GoRoute(
      path: '/track-booking/:id',
      builder: (context, state) {
        final requestId = state.pathParameters['id']!;
        return TrackBookingScreen(requestId: requestId);
      },
    ),
    GoRoute(
      path: '/driver-home',
      builder: (context, state) => const DriverHomeScreen(),
    ),
    GoRoute(
      path: '/driver-jobs',
      builder: (context, state) => const DriverJobsScreen(),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/driver-verification',
      builder: (context, state) => const DriverVerificationScreen(),
    ),
    
    GoRoute(
      path: '/admin-approvals',
      builder: (context, state) => const AdminDriverApprovalScreen(),
    ),
  ],
);

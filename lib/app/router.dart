import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../features/admin/presentation/screens/add_partner_invite_screen.dart';
import '../features/admin/presentation/screens/admin_services_screen.dart';
import '../features/admin/presentation/screens/partner_applications_screen.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/otp_verification_screen.dart';
import '../features/auth/presentation/screens/registration_screen.dart';
import '../features/auth/presentation/screens/profile_screen.dart';
import '../features/location/presentation/screens/location_selection_screen.dart';
import '../features/onboarding/presentation/welcome_screen.dart';
import '../features/partner/presentation/screens/partner_dashboard_screen.dart';
import '../features/partner/presentation/screens/partner_application_pending_screen.dart';
import '../features/partner/presentation/screens/partner_registration_screen.dart';
import '../features/projects/presentation/screens/labor_booking_screen.dart';
import '../features/projects/presentation/screens/labor_requests_screen.dart';
import '../features/projects/presentation/screens/project_home_screen.dart';
import '../features/splash/presentation/splash_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegistrationScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/otp',
        builder: (context, state) => const OtpVerificationScreen(),
      ),
      GoRoute(
        path: '/location',
        builder: (context, state) => const LocationSelectionScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const ProjectHomeScreen(),
      ),
      GoRoute(
        path: '/book-labor',
        builder: (context, state) => LaborBookingScreen(
          initialTrade: state.uri.queryParameters['trade'],
          initialServiceId: state.uri.queryParameters['serviceId'],
        ),
      ),
      GoRoute(
        path: '/bookings',
        builder: (context, state) => const LaborRequestsScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/partners',
        builder: (context, state) => const PartnerApplicationsScreen(),
      ),
      GoRoute(
        path: '/admin/partners/add',
        builder: (context, state) => const AddPartnerInviteScreen(),
      ),
      GoRoute(
        path: '/admin/services',
        builder: (context, state) => const AdminServicesScreen(),
      ),
      GoRoute(
        path: '/partner',
        builder: (context, state) => const PartnerDashboardScreen(),
      ),
      GoRoute(
        path: '/partner/pending',
        builder: (context, state) => const PartnerApplicationPendingScreen(),
      ),
      GoRoute(
        path: '/partner/register',
        builder: (context, state) => const PartnerRegistrationScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
});

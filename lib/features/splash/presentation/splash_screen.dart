import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/storage/app_storage.dart';
import '../../auth/presentation/providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    scheduleMicrotask(_navigate);
  }

  Future<void> _navigate() async {
    await ref.read(authProvider.notifier).restoreSession();
    final storage = AppStorage.instance;
    final onboarding = await storage.isOnboardingCompleted();
    final location = await storage.getLocation();
    final token = await storage.getToken();
    final preferredView = await storage.getPreferredAppView();

    if (!mounted) return;
    if (ref.read(authProvider).isAdmin) {
      context.go('/admin');
    } else if (ref.read(authProvider).isPartnerApplicationPending) {
      context.go('/partner/pending');
    } else if (token != null &&
        token.isNotEmpty &&
        ref.read(authProvider).isPartner &&
        preferredView == 'partner') {
      context.go('/partner');
    } else if (token != null && token.isNotEmpty) {
      context.go(
        location != null && location.isNotEmpty ? '/home' : '/location',
      );
    } else if (onboarding) {
      context.go('/login');
    } else {
      context.go('/welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.home_repair_service_rounded,
              size: 72,
              color: Color(0xFF635BDB),
            ),
            SizedBox(height: 16),
            Text(
              'Project Workforce',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFF20223A),
              ),
            ),
            SizedBox(height: 28),
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}

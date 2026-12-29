import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/providers/auth_provider.dart';

class PartnerApplicationPendingScreen extends ConsumerWidget {
  const PartnerApplicationPendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Partner application', style: TextStyle(fontWeight: FontWeight.w800)),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 38,
                backgroundColor: Color(0xFFFFF3D8),
                child: Icon(Icons.hourglass_top_rounded, color: Color(0xFFB06A00), size: 34),
              ),
              const SizedBox(height: 18),
              const Text(
                'Application submitted',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your service partner profile is waiting for approval. Once it is approved, sign in with this phone number to access available labor requests.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF85899A), fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: () async {
                  await ref.read(authProvider.notifier).logout();
                  if (context.mounted) context.go('/welcome');
                },
                child: const Text('Back to welcome'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

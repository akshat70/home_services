import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../features/location/presentation/providers/location_provider.dart';
import '../../../services/domain/service_catalog.dart';

class ProjectHomeScreen extends ConsumerWidget {
  const ProjectHomeScreen({super.key});

  static const _primary = Color(0xFF635BDB);
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customer = ref.watch(authProvider).customer;
    final address = ref.watch(locationProvider).address;
    final firstName = customer?.name.trim().split(' ').first;
    final greeting = firstName == null || firstName.isEmpty
        ? 'Plan your next project'
        : 'Hi, $firstName';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 20,
        title: InkWell(
          onTap: () => context.push('/location'),
          borderRadius: BorderRadius.circular(10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      address?.label.isNotEmpty == true
                          ? address!.label
                          : 'Select project address',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    Text(
                      address?.address.isNotEmpty == true
                          ? address!.address
                          : 'Choose a site for your project',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF85899A)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text(
            greeting,
            style: const TextStyle(fontSize: 14, color: Color(0xFF85899A)),
          ),
          const SizedBox(height: 6),
          const Text(
            'Build your crew.\nMove your project forward.',
            style: TextStyle(
              color: Color(0xFF20223A),
              fontSize: 27,
              height: 1.15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 18),
          _ProjectHero(onBook: () => context.push('/book-labor')),
          const SizedBox(height: 26),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Find workers by trade',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: () => context.push('/book-labor'),
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<ServiceOption>>(
            stream: watchActiveServices(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Could not load services. Please try again later.');
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final services = snapshot.data!;
              if (services.isEmpty) {
                return const Text('Services are not available yet. Please check back soon.');
              }
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: services.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.6,
                ),
                itemBuilder: (context, index) {
                  final service = services[index];
                  return InkWell(
                    onTap: () => context.push(
                      '/book-labor?serviceId=${Uri.encodeComponent(service.id)}&trade=${Uri.encodeComponent(service.name)}',
                    ),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFECECF2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.construction_rounded, color: _primary, size: 22),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              service.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 24),
          const Text(
            'How booking works',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          const _StepCard(
            number: '01',
            title: 'Tell us what you need',
            subtitle: 'Choose project type, trade, crew size and budget.',
          ),
          const SizedBox(height: 9),
          const _StepCard(
            number: '02',
            title: 'Set your site and schedule',
            subtitle: 'Share where the work is and when the crew should start.',
          ),
          const SizedBox(height: 9),
          const _StepCard(
            number: '03',
            title: 'Track your request',
            subtitle: 'See your labor requests and their status in one place.',
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => context.push('/bookings'),
            icon: const Icon(Icons.assignment_outlined),
            label: const Text('View my labor requests'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              foregroundColor: _primary,
              side: const BorderSide(color: _primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) context.push('/bookings');
          if (index == 2) context.push('/profile');
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.assignment_outlined), label: 'Requests'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}

class _ProjectHero extends StatelessWidget {
  const _ProjectHero({required this.onBook});

  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF292C68), Color(0xFF655ED0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.engineering_rounded, color: Color(0xFFDAD8FF), size: 34),
          const SizedBox(height: 14),
          const Text(
            'From one worker to a full crew',
            style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Request the labor you need for construction, renovation and site work.',
            style: TextStyle(color: Color(0xFFE5E4FF), fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onBook,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('Plan a labor booking'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF37337E),
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.number, required this.title, required this.subtitle});

  final String number;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECECF2)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFF0EFFC),
            child: Text(number, style: const TextStyle(color: Color(0xFF635BDB), fontSize: 10, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(subtitle, style: const TextStyle(color: Color(0xFF85899A), fontSize: 11, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

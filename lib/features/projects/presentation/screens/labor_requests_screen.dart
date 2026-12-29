import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class LaborRequestsScreen extends StatelessWidget {
  const LaborRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('My labor requests', style: TextStyle(fontWeight: FontWeight.w800)),
        leading: IconButton(
          onPressed: () => context.go('/home'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/book-labor'),
        icon: const Icon(Icons.add),
        label: const Text('New request'),
      ),
      body: user == null
          ? const Center(child: Text('Log in to view your labor requests.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('customers')
                  .doc(user.uid)
                  .collection('bookings')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Could not load your requests. Check Firestore setup and rules.'),
                    ),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final requests = snapshot.data?.docs ?? const [];
                if (requests.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.engineering_outlined, size: 56, color: Color(0xFF8F8BBF)),
                          const SizedBox(height: 12),
                          const Text('No labor requests yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          const Text(
                            'Tell us about your project and the crew you need.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF85899A)),
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: () => context.push('/book-labor'),
                            child: const Text('Create a request'),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
                  itemCount: requests.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _RequestCard(data: requests[index].data()),
                );
              },
            ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final startDate = data['startDate'];
    final dateText = startDate is Timestamp
        ? '${startDate.toDate().day}/${startDate.toDate().month}/${startDate.toDate().year}'
        : 'Date pending';
    final status = data['status']?.toString() ?? 'Requested';
    final workers = data['workerCount'] ?? 1;
    final budget = data['budget'] ?? 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFECECF2)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  data['trade']?.toString() ?? 'Labor crew',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0EFFC),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(status, style: const TextStyle(color: Color(0xFF635BDB), fontSize: 11, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(data['projectType']?.toString() ?? '', style: const TextStyle(color: Color(0xFF85899A), fontSize: 12)),
          const Divider(height: 22),
          _RequestLine(icon: Icons.groups_2_outlined, text: '$workers workers · ${data['durationDays'] ?? 1} days'),
          const SizedBox(height: 8),
          _RequestLine(icon: Icons.calendar_month_outlined, text: 'Preferred start: $dateText'),
          const SizedBox(height: 8),
          _RequestLine(icon: Icons.location_on_outlined, text: data['siteLocation']?.toString() ?? ''),
          const SizedBox(height: 8),
          _RequestLine(icon: Icons.currency_rupee_rounded, text: 'Budget: ₹$budget'),
          if ((data['notes']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(data['notes'].toString(), style: const TextStyle(color: Color(0xFF626678), fontSize: 12, height: 1.35)),
          ],
        ],
      ),
    );
  }
}

class _RequestLine extends StatelessWidget {
  const _RequestLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 17, color: const Color(0xFF635BDB)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: Color(0xFF626678)))),
        ],
      );
}

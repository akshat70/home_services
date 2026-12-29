import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/providers/auth_provider.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    await ref.read(authProvider.notifier).logout();
    if (context.mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(authProvider).isAdmin;
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Admin dashboard', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (isAdmin) ...[
            IconButton(
              tooltip: 'Manage services',
              onPressed: () => context.push('/admin/services'),
              icon: const Icon(Icons.home_repair_service_outlined),
            ),
            IconButton(
              tooltip: 'Add partner',
              onPressed: () => context.push('/admin/partners/add'),
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
            IconButton(
              tooltip: 'Partner applications',
              onPressed: () => context.push('/admin/partners'),
              icon: const Icon(Icons.engineering_outlined),
            ),
          ],
          TextButton.icon(
            onPressed: () => _logout(context, ref),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Log out'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: !isAdmin
          ? const _DashboardMessage(
              icon: Icons.lock_outline_rounded,
              title: 'Admin access required',
              message: 'Sign in with an account that has the Firebase admin claim.',
            )
          : user == null
          ? const Center(child: Text('Sign in with an admin account to continue.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('customers')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const _DashboardMessage(
                    icon: Icons.lock_outline_rounded,
                    title: 'Could not load customer data',
                    message: 'Check that this account has the admin claim and Firestore rules are deployed.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final customers = snapshot.data!.docs;
                if (customers.isEmpty) {
                  return const _DashboardMessage(
                    icon: Icons.people_outline_rounded,
                    title: 'No customer profiles yet',
                    message: 'Registered customers will appear here.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  itemCount: customers.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
                        child: Text(
                          '${customers.length} customer${customers.length == 1 ? '' : 's'}',
                          style: const TextStyle(
                            color: Color(0xFF626678),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }
                    final doc = customers[index - 1];
                    return _CustomerCard(
                      key: ValueKey(doc.id),
                      customerId: doc.id,
                      data: doc.data(),
                    );
                  },
                );
              },
            ),
    );
  }
}

class _CustomerCard extends StatefulWidget {
  const _CustomerCard({super.key, required this.customerId, required this.data});

  final String customerId;
  final Map<String, dynamic> data;

  @override
  State<_CustomerCard> createState() => _CustomerCardState();
}

class _CustomerCardState extends State<_CustomerCard> {
  bool _showBookings = false;

  @override
  Widget build(BuildContext context) {
    final name = widget.data['name']?.toString().trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECECF2)),
      ),
      child: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.fromLTRB(15, 7, 15, 7),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFF0EFFC),
              child: Icon(Icons.person_outline_rounded, color: Color(0xFF635BDB)),
            ),
            title: Text(
              name == null || name.isEmpty ? 'Unnamed customer' : name,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                '${widget.data['mobile'] ?? 'No phone'}\n${widget.data['email'] ?? 'No email'}',
                style: const TextStyle(height: 1.4, fontSize: 12),
              ),
            ),
            isThreeLine: true,
            trailing: IconButton(
              tooltip: _showBookings ? 'Hide bookings' : 'Show bookings',
              onPressed: () => setState(() => _showBookings = !_showBookings),
              icon: Icon(
                _showBookings ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              ),
            ),
            onTap: () => setState(() => _showBookings = !_showBookings),
          ),
          if (_showBookings)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: _CustomerBookings(customerId: widget.customerId),
            ),
        ],
      ),
    );
  }
}

class _CustomerBookings extends StatelessWidget {
  const _CustomerBookings({required this.customerId});

  final String customerId;

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('customers')
        .doc(customerId)
        .collection('bookings');
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Could not load this customer’s bookings. Check admin Firestore rules.',
            style: TextStyle(color: Colors.redAccent, fontSize: 12),
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final bookings = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final aDate = a.data()['createdAt'];
            final bDate = b.data()['createdAt'];
            final aMillis = aDate is Timestamp ? aDate.millisecondsSinceEpoch : 0;
            final bMillis = bDate is Timestamp ? bDate.millisecondsSinceEpoch : 0;
            return bMillis.compareTo(aMillis);
          });
        if (bookings.isEmpty) {
          return const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'No labor bookings yet.',
              style: TextStyle(color: Color(0xFF85899A), fontSize: 12),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 8),
            for (final booking in bookings)
              _BookingSummary(data: booking.data()),
          ],
        );
      },
    );
  }
}

class _BookingSummary extends StatelessWidget {
  const _BookingSummary({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final startDate = data['startDate'];
    final date = startDate is Timestamp
        ? '${startDate.toDate().day}/${startDate.toDate().month}/${startDate.toDate().year}'
        : 'Date pending';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${data['trade'] ?? 'Labor'} · ${data['status'] ?? 'Requested'}',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${data['projectType'] ?? 'Project'} · ${data['workerCount'] ?? 1} workers · ${data['durationDays'] ?? 1} days',
            style: const TextStyle(color: Color(0xFF626678), fontSize: 11),
          ),
          const SizedBox(height: 3),
          Text(
            '$date · ${data['siteLocation'] ?? ''} · Budget ₹${data['budget'] ?? 0}',
            style: const TextStyle(color: Color(0xFF85899A), fontSize: 11),
          ),
          if ((data['notes']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(data['notes'].toString(), style: const TextStyle(fontSize: 11)),
          ],
        ],
      ),
    );
  }
}

class _DashboardMessage extends StatelessWidget {
  const _DashboardMessage({required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: const Color(0xFF635BDB)),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF85899A), fontSize: 12, height: 1.4)),
            ],
          ),
        ),
      );
}

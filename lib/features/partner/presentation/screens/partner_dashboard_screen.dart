import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/presentation/providers/auth_provider.dart';

class PartnerDashboardScreen extends ConsumerWidget {
  const PartnerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPartner = ref.watch(authProvider).isPartner;
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName?.trim();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F8FB),
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Partner workspace', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text(
                displayName != null && displayName.isNotEmpty
                    ? displayName
                    : user?.phoneNumber ?? 'Service partner',
                style: const TextStyle(color: Color(0xFF85899A), fontSize: 11),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Log out',
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Open requests'),
              Tab(text: 'My jobs'),
            ],
          ),
        ),
        body: !isPartner
            ? const _PartnerMessage(
                icon: Icons.lock_outline_rounded,
                title: 'Partner access required',
                message: 'Sign in with a partner account enabled by the platform administrator.',
              )
            : user == null
            ? const _PartnerMessage(
                icon: Icons.person_outline_rounded,
                title: 'Please sign in',
                message: 'Log in with your registered service partner phone number.',
              )
            : TabBarView(
                children: [
                  _JobFeed(
                    userId: user.uid,
                    available: true,
                  ),
                  _JobFeed(
                    userId: user.uid,
                    available: false,
                  ),
                ],
              ),
      ),
    );
  }
}

class _JobFeed extends StatelessWidget {
  const _JobFeed({required this.userId, required this.available});

  final String userId;
  final bool available;

  @override
  Widget build(BuildContext context) {
    if (available) {
      return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('partners')
            .doc(userId)
            .get(),
        builder: (context, partnerSnapshot) {
          if (partnerSnapshot.hasError) {
            return const _PartnerMessage(
              icon: Icons.cloud_off_outlined,
              title: 'Could not load partner profile',
              message: 'Check your approved partner profile and try again.',
            );
          }
          if (!partnerSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final partnerTrade = partnerSnapshot.data?.data()?['trade']
                  ?.toString()
                  .trim() ??
              '';
          final partnerServiceId = partnerSnapshot.data?.data()?['serviceId']
              ?.toString();
          if (partnerTrade.isEmpty) {
            return const _PartnerMessage(
              icon: Icons.work_outline_rounded,
              title: 'Trade not set',
              message: 'Ask the administrator to add a primary trade to your partner profile.',
            );
          }
          final serviceId = partnerServiceId?.trim() ?? '';
          if (serviceId.isEmpty) {
            return _buildFeed(context, partnerTrade: partnerTrade);
          }
          return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: FirebaseFirestore.instance.collection('services').doc(serviceId).get(),
            builder: (context, serviceSnapshot) => _buildFeed(
              context,
              partnerTrade: partnerTrade,
              partnerServiceId: serviceId,
              partnerMatchesAllTrades:
                  serviceSnapshot.data?.data()?['matchesAllTrades'] == true,
            ),
          );
        },
      );
    }
    return _buildFeed(context);
  }

  Widget _buildFeed(
    BuildContext context, {
    String? partnerTrade,
    String? partnerServiceId,
    bool partnerMatchesAllTrades = false,
  }) {
    final query = available
        ? FirebaseFirestore.instance
              .collectionGroup('bookings')
              .where('status', isEqualTo: 'Requested')
        : FirebaseFirestore.instance
              .collectionGroup('bookings')
              .where('partnerId', isEqualTo: userId);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          final errorCode = error is FirebaseException ? error.code : 'unknown';
          final errorMessage = error is FirebaseException
              ? error.message
              : error.toString();
          return _PartnerMessage(
            icon: Icons.cloud_off_outlined,
            title: 'Could not load jobs',
            message:
                'Firestore returned "$errorCode". $errorMessage',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final jobs = available
            ? snapshot.data!.docs.where((job) {
                final requestedTrade =
                    job.data()['trade']?.toString().trim() ?? '';
                final requestedServiceId = job.data()['serviceId']?.toString();
                return partnerMatchesAllTrades ||
                    (partnerServiceId != null &&
                        partnerServiceId.isNotEmpty &&
                        requestedServiceId == partnerServiceId) ||
                    requestedTrade.toLowerCase() == partnerTrade!.toLowerCase();
              }).toList()
            : snapshot.data!.docs;
        if (jobs.isEmpty) {
          return _PartnerMessage(
            icon: available ? Icons.search_off_rounded : Icons.assignment_turned_in_outlined,
            title: available ? 'No matching requests right now' : 'No accepted jobs yet',
            message: available
                ? 'New requests for $partnerTrade will appear here.'
                : 'Jobs you accept will appear here with their project details.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          itemCount: jobs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) => _PartnerJobCard(
            key: ValueKey(jobs[index].id),
            document: jobs[index],
            available: available,
          ),
        );
      },
    );
  }
}

class _PartnerJobCard extends StatefulWidget {
  const _PartnerJobCard({
    super.key,
    required this.document,
    required this.available,
  });

  final QueryDocumentSnapshot<Map<String, dynamic>> document;
  final bool available;

  @override
  State<_PartnerJobCard> createState() => _PartnerJobCardState();
}

class _PartnerJobCardState extends State<_PartnerJobCard> {
  bool _accepting = false;

  Future<void> _accept() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _accepting) return;
    setState(() => _accepting = true);
    try {
      await widget.document.reference.update({
        'status': 'Accepted',
        'partnerId': user.uid,
        'partnerName': user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : 'Service partner',
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request accepted. It is now in My jobs.')),
        );
      }
    } on FirebaseException catch (error) {
      if (!mounted) return;
      final message = error.code == 'permission-denied'
          ? 'Could not accept this request. Check partner Firestore rules.'
          : 'Could not accept this request. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _accepting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.document.data();
    final startDate = data['startDate'];
    final date = startDate is Timestamp
        ? '${startDate.toDate().day}/${startDate.toDate().month}/${startDate.toDate().year}'
        : 'Date pending';
    final workerCount = data['workerCount'] ?? 1;
    final duration = data['durationDays'] ?? 1;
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
            children: [
              Expanded(
                child: Text(
                  data['trade']?.toString() ?? 'Labor request',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              _StatusTag(text: data['status']?.toString() ?? 'Requested'),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            data['projectType']?.toString() ?? 'Project',
            style: const TextStyle(color: Color(0xFF85899A), fontSize: 12),
          ),
          const Divider(height: 22),
          _JobDetail(icon: Icons.groups_2_outlined, text: '$workerCount workers · $duration days'),
          const SizedBox(height: 8),
          _JobDetail(icon: Icons.calendar_month_outlined, text: 'Start date: $date'),
          const SizedBox(height: 8),
          _JobDetail(icon: Icons.location_on_outlined, text: data['siteLocation']?.toString() ?? 'Site not provided'),
          const SizedBox(height: 8),
          _JobDetail(icon: Icons.currency_rupee_rounded, text: 'Budget: ₹${data['budget'] ?? 0}'),
          if ((data['notes']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(data['notes'].toString(), style: const TextStyle(color: Color(0xFF626678), fontSize: 12, height: 1.4)),
          ],
          if (widget.available) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _accepting ? null : _accept,
              icon: _accepting
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(_accepting ? 'Accepting…' : 'Accept request'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
            ),
          ],
        ],
      ),
    );
  }
}

class _JobDetail extends StatelessWidget {
  const _JobDetail({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, size: 17, color: const Color(0xFF635BDB)),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(color: Color(0xFF626678), fontSize: 12))),
        ],
      );
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF0EFFC),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: const TextStyle(color: Color(0xFF635BDB), fontSize: 10, fontWeight: FontWeight.w800),
        ),
      );
}

class _PartnerMessage extends StatelessWidget {
  const _PartnerMessage({required this.icon, required this.title, required this.message});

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
              Icon(icon, color: const Color(0xFF635BDB), size: 50),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF85899A), fontSize: 12, height: 1.4)),
            ],
          ),
        ),
      );
}

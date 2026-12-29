import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class PartnerApplicationsScreen extends StatelessWidget {
  const PartnerApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Partner applications', style: TextStyle(fontWeight: FontWeight.w800)),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('partners')
            .where('status', isEqualTo: 'pending')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _Message(
              title: 'Could not load applications',
              message: 'Check the admin claim and Firestore rules.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final applications = snapshot.data!.docs;
          if (applications.isEmpty) {
            return const _Message(
              title: 'No pending applications',
              message: 'New service partner applications will appear here.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: applications.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _ApplicationCard(
              key: ValueKey(applications[index].id),
              document: applications[index],
            ),
          );
        },
      ),
    );
  }
}

class _ApplicationCard extends StatefulWidget {
  const _ApplicationCard({super.key, required this.document});

  final QueryDocumentSnapshot<Map<String, dynamic>> document;

  @override
  State<_ApplicationCard> createState() => _ApplicationCardState();
}

class _ApplicationCardState extends State<_ApplicationCard> {
  bool _working = false;

  Future<void> _setStatus(String status) async {
    setState(() => _working = true);
    try {
      await widget.document.reference.update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Partner application $status.')),
        );
      }
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.code == 'permission-denied'
                ? 'Approval was denied. Deploy the latest Firestore rules.'
                : 'Could not update the application. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.document.data();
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
          Text(data['businessName']?.toString() ?? 'Crew application', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text('${data['contactName'] ?? ''} · ${data['mobile'] ?? ''}', style: const TextStyle(color: Color(0xFF626678), fontSize: 12)),
          const SizedBox(height: 4),
          Text(data['email']?.toString() ?? '', style: const TextStyle(color: Color(0xFF626678), fontSize: 12)),
          const Divider(height: 22),
          Text('Trade: ${data['trade'] ?? ''}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Text('Crew capacity: ${data['crewCapacity'] ?? 1} · Area: ${data['serviceArea'] ?? ''}', style: const TextStyle(color: Color(0xFF626678), fontSize: 12)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _working ? null : () => _setStatus('rejected'),
                  style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFB3261E)),
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _working ? null : () => _setStatus('approved'),
                  child: _working
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Approve partner'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.engineering_outlined, color: Color(0xFF635BDB), size: 48),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF85899A), fontSize: 12)),
            ],
          ),
        ),
      );
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../services/domain/service_catalog.dart';

class AdminServicesScreen extends StatefulWidget {
  const AdminServicesScreen({super.key});

  @override
  State<AdminServicesScreen> createState() => _AdminServicesScreenState();
}

class _AdminServicesScreenState extends State<AdminServicesScreen> {
  final _services = FirebaseFirestore.instance.collection('services');

  Future<void> _editService({
    String? id,
    String initialName = '',
    bool matchesAllTrades = false,
  }) async {
    final nameController = TextEditingController(text: initialName);
    var allTrades = matchesAllTrades;
    final result = await showDialog<({String name, bool matchesAllTrades})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(id == null ? 'Add service' : 'Edit service'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Service name'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: allTrades,
                onChanged: (value) => setDialogState(() => allTrades = value ?? false),
                title: const Text('Matches every labor request'),
                subtitle: const Text('Use for a general construction crew.'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(dialogContext, (name: name, matchesAllTrades: allTrades));
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    if (result == null) return;

    try {
      final reference = id == null ? _services.doc() : _services.doc(id);
      await reference.set({
        'name': result.name,
        'active': true,
        'matchesAllTrades': result.matchesAllTrades,
        'updatedAt': FieldValue.serverTimestamp(),
        if (id == null) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.code == 'permission-denied'
              ? 'Admin access was denied. Deploy the latest Firestore rules.'
              : 'Could not save the service. Please try again.')),
        );
      }
    }
  }

  Future<void> _setActive(String id, bool active) async {
    try {
      await _services.doc(id).update({
        'active': active,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.code == 'permission-denied'
              ? 'Admin access was denied. Deploy the latest Firestore rules.'
              : 'Could not update the service. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Manage services', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Add service',
            onPressed: () => _editService(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _services.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Could not load services. Check admin access.'));
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs.toList()
                  ..sort((a, b) => (a.data()['name']?.toString() ?? '')
                      .toLowerCase()
                      .compareTo((b.data()['name']?.toString() ?? '').toLowerCase()));
                if (docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Text(
                        'No services in Firestore yet. Use + to add the services your business provides.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final active = data['active'] != false;
                    return Card(
                      color: Colors.white,
                      child: ListTile(
                        title: Text(data['name']?.toString() ?? 'Service', style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(data['matchesAllTrades'] == true
                            ? 'Available for every labor request'
                            : active ? 'Available to customers and partners' : 'Hidden from new requests'),
                        leading: Icon(active ? Icons.construction_outlined : Icons.visibility_off_outlined),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              _editService(
                                id: doc.id,
                                initialName: data['name']?.toString() ?? '',
                                matchesAllTrades: data['matchesAllTrades'] == true,
                              );
                            } else {
                              _setActive(doc.id, !active);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(value: 'toggle', child: Text(active ? 'Disable' : 'Enable')),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}

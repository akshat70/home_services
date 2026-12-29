import 'package:cloud_firestore/cloud_firestore.dart';

class ServiceOption {
  const ServiceOption({
    required this.id,
    required this.name,
    this.active = true,
    this.matchesAllTrades = false,
  });

  final String id;
  final String name;
  final bool active;
  final bool matchesAllTrades;

  factory ServiceOption.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    return ServiceOption(
      id: document.id,
      name: data['name']?.toString() ?? document.id,
      active: data['active'] != false,
      matchesAllTrades: data['matchesAllTrades'] == true,
    );
  }
}

Stream<List<ServiceOption>> watchActiveServices() {
  return FirebaseFirestore.instance
      .collection('services')
      .snapshots()
      .map((snapshot) {
        final services = snapshot.docs
            .map(ServiceOption.fromDocument)
            .where((service) => service.active)
            .toList()
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        return services;
      });
}

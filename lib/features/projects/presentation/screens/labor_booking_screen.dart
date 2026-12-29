import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../services/domain/service_catalog.dart';

class LaborBookingScreen extends StatefulWidget {
  const LaborBookingScreen({super.key, this.initialTrade, this.initialServiceId});

  final String? initialTrade;
  final String? initialServiceId;

  @override
  State<LaborBookingScreen> createState() => _LaborBookingScreenState();
}

class _LaborBookingScreenState extends State<LaborBookingScreen> {
  static const _projectTypes = [
    'Residential construction',
    'Commercial construction',
    'Renovation or repair',
    'Other project',
  ];
  final _formKey = GlobalKey<FormState>();
  final _site = TextEditingController();
  final _budget = TextEditingController();
  final _notes = TextEditingController();
  String _projectType = _projectTypes.first;
  String _serviceId = '';
  String _trade = '';
  List<ServiceOption> _services = const [];
  StreamSubscription<List<ServiceOption>>? _servicesSubscription;
  int _workers = 1;
  int _days = 1;
  DateTime? _startDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _serviceId = widget.initialServiceId ?? '';
    _trade = widget.initialTrade ?? '';
    _servicesSubscription = watchActiveServices().listen((services) {
      if (!mounted) return;
      final selected = services.where((service) =>
          service.id == _serviceId || service.name == _trade);
      setState(() {
        _services = services;
        if (selected.isNotEmpty) {
          _serviceId = selected.first.id;
          _trade = selected.first.name;
        } else if (services.isNotEmpty) {
          _serviceId = services.first.id;
          _trade = services.first.name;
        } else {
          _serviceId = '';
          _trade = '';
        }
      });
    }, onError: (Object _) {
      if (mounted) setState(() => _services = const []);
    });
  }

  @override
  void dispose() {
    _servicesSubscription?.cancel();
    _site.dispose();
    _budget.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (selected != null) setState(() => _startDate = selected);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_serviceId.isEmpty || _trade.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active services are available yet.')),
      );
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to request a labor crew.')),
      );
      context.go('/login');
      return;
    }
    if (_startDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a preferred start date.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance
          .collection('customers')
          .doc(user.uid)
          .collection('bookings')
          .add({
            'customerId': user.uid,
            'customerPhone': user.phoneNumber,
            'projectType': _projectType,
            'trade': _trade,
            'serviceId': _serviceId,
            'workerCount': _workers,
            'durationDays': _days,
            'startDate': Timestamp.fromDate(_startDate!),
            'siteLocation': _site.text.trim(),
            'budget': int.parse(_budget.text.trim()),
            'notes': _notes.text.trim(),
            'status': 'Requested',
            'createdAt': FieldValue.serverTimestamp(),
          });
      if (!mounted) return;
      context.go('/bookings');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Labor request submitted.')),
      );
    } on FirebaseException catch (error) {
      if (!mounted) return;
      final message = switch (error.code) {
        'permission-denied' => 'Request was denied. Deploy the latest firestore.rules and confirm you are signed in to this account.',
        'failed-precondition' => 'Cloud Firestore is not set up for this project yet.',
        _ => 'Could not submit your request. Check your connection and try again.',
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not submit your request. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Request labor', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            const Text(
              'Build the crew you need',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Share your project requirements and budget. We’ll save your request so you can track it.',
              style: TextStyle(color: Color(0xFF85899A), fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 22),
            _sectionLabel('Project type'),
            DropdownButtonFormField<String>(
              value: _projectType,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.domain_outlined)),
              items: _projectTypes.map((type) => DropdownMenuItem(value: type, child: Text(type))).toList(),
              onChanged: (value) => setState(() => _projectType = value ?? _projectType),
            ),
            const SizedBox(height: 18),
            _sectionLabel('Labor trade'),
            _services.isEmpty
                ? const Text('Services are not available yet. Please check back soon.')
                : DropdownButtonFormField<String>(
                    value: _serviceId,
                    decoration: const InputDecoration(prefixIcon: Icon(Icons.construction_outlined)),
                    items: _services.map((service) => DropdownMenuItem(
                      value: service.id,
                      child: Text(service.name),
                    )).toList(),
                    onChanged: (value) {
                      final selected = _services.where((service) => service.id == value);
                      if (selected.isNotEmpty) {
                        setState(() {
                          _serviceId = selected.first.id;
                          _trade = selected.first.name;
                        });
                      }
                    },
                  ),
            const SizedBox(height: 18),
            _sectionLabel('Crew size'),
            _CounterField(
              title: 'Workers',
              subtitle: 'How many people do you need?',
              value: _workers,
              minimum: 1,
              maximum: 100,
              onChanged: (value) => setState(() => _workers = value),
            ),
            const SizedBox(height: 10),
            _CounterField(
              title: 'Duration',
              subtitle: 'Estimated number of work days',
              value: _days,
              minimum: 1,
              maximum: 365,
              suffix: 'days',
              onChanged: (value) => setState(() => _days = value),
            ),
            const SizedBox(height: 18),
            _sectionLabel('Preferred start date'),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(_startDate == null ? 'Choose date' : _formatDate(_startDate!)),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                minimumSize: const Size.fromHeight(52),
                foregroundColor: const Color(0xFF20223A),
                side: const BorderSide(color: Color(0xFFE7E8EF)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 18),
            _sectionLabel('Project site'),
            TextFormField(
              controller: _site,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Area, city or full site address',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter the project site location'
                  : null,
            ),
            const SizedBox(height: 18),
            _sectionLabel('Total budget (₹)'),
            TextFormField(
              controller: _budget,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: 'Enter your total labor budget',
                prefixIcon: Icon(Icons.currency_rupee_rounded),
              ),
              validator: (value) {
                final amount = int.tryParse(value?.trim() ?? '');
                if (amount == null || amount <= 0) return 'Enter a budget greater than ₹0';
                return null;
              },
            ),
            const SizedBox(height: 18),
            _sectionLabel('Work details (optional)'),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Describe the work, experience or tools required',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _submit,
              icon: _isSaving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(_isSaving ? 'Submitting…' : 'Submit labor request'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
      );

  String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
}

class _CounterField extends StatelessWidget {
  const _CounterField({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.minimum,
    required this.maximum,
    required this.onChanged,
    this.suffix,
  });

  final String title;
  final String subtitle;
  final int value;
  final int minimum;
  final int maximum;
  final String? suffix;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE7E8EF)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(subtitle, style: const TextStyle(color: Color(0xFF85899A), fontSize: 11)),
              ],
            ),
          ),
          IconButton(
            onPressed: value <= minimum ? null : () => onChanged(value - 1),
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
          Text('$value${suffix == null ? '' : ' $suffix'}', style: const TextStyle(fontWeight: FontWeight.w800)),
          IconButton(
            onPressed: value >= maximum ? null : () => onChanged(value + 1),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
    );
  }
}

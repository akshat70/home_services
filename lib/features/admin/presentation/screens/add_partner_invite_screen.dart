import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../services/domain/service_catalog.dart';

class AddPartnerInviteScreen extends StatefulWidget {
  const AddPartnerInviteScreen({super.key});

  @override
  State<AddPartnerInviteScreen> createState() => _AddPartnerInviteScreenState();
}

class _AddPartnerInviteScreenState extends State<AddPartnerInviteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactName = TextEditingController();
  final _businessName = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _serviceArea = TextEditingController();
  String _serviceId = '';
  String _trade = '';
  List<ServiceOption> _services = const [];
  StreamSubscription<List<ServiceOption>>? _servicesSubscription;
  int _crewCapacity = 1;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _servicesSubscription = watchActiveServices().listen((services) {
      if (!mounted) return;
      setState(() {
        _services = services;
        if (services.isNotEmpty &&
            !services.any((service) => service.id == _serviceId)) {
          _serviceId = services.first.id;
          _trade = services.first.name;
        } else if (_serviceId.isNotEmpty) {
          final selected = services.where((service) => service.id == _serviceId);
          if (selected.isNotEmpty) _trade = selected.first.name;
        }
      });
    }, onError: (Object _) {
      if (mounted) setState(() => _services = const []);
    });
  }

  @override
  void dispose() {
    _servicesSubscription?.cancel();
    _contactName.dispose();
    _businessName.dispose();
    _email.dispose();
    _mobile.dispose();
    _serviceArea.dispose();
    super.dispose();
  }

  Future<void> _invite() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    if (_serviceId.isEmpty || _trade.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add an active service before inviting a partner.')),
      );
      return;
    }
    setState(() => _saving = true);
    final phone = '+91${_mobile.text.trim()}';
    final inviteRef = FirebaseFirestore.instance
        .collection('partnerInvites')
        .doc(phone);
    try {
      final existing = await inviteRef.get();
      if (existing.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('An invitation already exists for this number.')),
          );
        }
        return;
      }
      await inviteRef.set({
        'mobile': phone,
        'contactName': _contactName.text.trim(),
        'businessName': _businessName.text.trim(),
        'email': _email.text.trim(),
        'trade': _trade,
        'serviceId': _serviceId,
        'crewCapacity': _crewCapacity,
        'serviceArea': _serviceArea.text.trim(),
        'status': 'invited',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Partner invitation created for $phone.')),
        );
        Navigator.of(context).pop();
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.code == 'permission-denied'
                ? 'Admin access was denied. Deploy the latest Firestore rules.'
                : 'Could not create the invitation. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Add partner', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            const Text(
              'Invite a service partner',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'They’ll verify this phone number with OTP to activate their approved partner account.',
              style: TextStyle(color: Color(0xFF85899A), fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 20),
            _textField(_contactName, 'Contact person', required: true),
            _textField(_businessName, 'Business or crew name', required: true),
            _textField(
              _email,
              'Email address',
              keyboardType: TextInputType.emailAddress,
              validator: (value) => RegExp(r'^.+@.+\.[A-Za-z]+$').hasMatch(value?.trim() ?? '')
                  ? null
                  : 'Enter a valid email address',
            ),
            TextFormField(
              controller: _mobile,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: const InputDecoration(labelText: 'Mobile number', prefixText: '+91 ', counterText: ''),
              validator: (value) => RegExp(r'^[6-9][0-9]{9}$').hasMatch(value?.trim() ?? '')
                  ? null
                  : 'Enter a valid 10-digit Indian mobile number',
            ),
            const SizedBox(height: 12),
            _services.isEmpty
                ? const Text('Add a service from Manage services before inviting a partner.')
                : DropdownButtonFormField<String>(
                    value: _serviceId,
                    decoration: const InputDecoration(labelText: 'Primary service'),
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
            const SizedBox(height: 12),
            _textField(_serviceArea, 'Service area', required: true),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(child: Text('Crew capacity', style: TextStyle(fontWeight: FontWeight.w700))),
                IconButton(
                  onPressed: _crewCapacity > 1 ? () => setState(() => _crewCapacity--) : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                Text('$_crewCapacity'),
                IconButton(
                  onPressed: _crewCapacity < 100 ? () => setState(() => _crewCapacity++) : null,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _invite,
              child: _saving
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Create invitation'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    bool required = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label),
        validator: validator ?? (value) => !required || (value?.trim().isNotEmpty ?? false)
            ? null
            : 'Enter $label',
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/domain/auth_models.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../services/domain/service_catalog.dart';

class PartnerRegistrationScreen extends ConsumerStatefulWidget {
  const PartnerRegistrationScreen({super.key});

  @override
  ConsumerState<PartnerRegistrationScreen> createState() =>
      _PartnerRegistrationScreenState();
}

class _PartnerRegistrationScreenState
    extends ConsumerState<PartnerRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactName = TextEditingController();
  final _businessName = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _area = TextEditingController();
  String _serviceId = '';
  String _trade = '';
  List<ServiceOption> _services = const [];
  StreamSubscription<List<ServiceOption>>? _servicesSubscription;
  int _crewCapacity = 1;

  @override
  void initState() {
    super.initState();
    final details = ref.read(authProvider).partnerRegistration;
    if (details != null) {
      _contactName.text = details.contactName;
      _businessName.text = details.businessName;
      _email.text = details.email;
      _mobile.text = details.mobile.replaceFirst(RegExp(r'^\+91'), '');
      _area.text = details.serviceArea;
      _trade = details.trade;
      _serviceId = details.serviceId;
      _crewCapacity = details.crewCapacity;
    }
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
    _contactName.dispose();
    _businessName.dispose();
    _email.dispose();
    _mobile.dispose();
    _area.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_serviceId.isEmpty || _trade.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active services are available yet.')),
      );
      return;
    }
    await ref.read(authProvider.notifier).sendPartnerRegistrationOtp(
      PartnerRegistrationDetails(
        contactName: _contactName.text.trim(),
        businessName: _businessName.text.trim(),
        email: _email.text.trim(),
        mobile: '+91${_mobile.text.trim()}',
        trade: _trade,
        serviceId: _serviceId,
        crewCapacity: _crewCapacity,
        serviceArea: _area.text.trim(),
      ),
    );
    if (mounted && ref.read(authProvider).error == null) context.push('/otp');
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Partner application', style: TextStyle(fontWeight: FontWeight.w800)),
        leading: IconButton(
          onPressed: () {
            ref.read(authProvider.notifier).clearError();
            context.go('/welcome');
          },
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            const Text(
              'Tell us about your crew',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'We’ll verify your phone and review your partner application before you can accept requests.',
              style: TextStyle(color: Color(0xFF85899A), fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _contactName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Contact person'),
              validator: (value) => value == null || value.trim().length < 2
                  ? 'Enter the contact person’s name'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _businessName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Business or crew name'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter your business or crew name'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email address'),
              validator: (value) => RegExp(r'^.+@.+\.[A-Za-z]+$')
                      .hasMatch(value?.trim() ?? '')
                  ? null
                  : 'Enter a valid email address',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _mobile,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: const InputDecoration(
                labelText: 'Mobile number',
                prefixText: '+91 ',
                counterText: '',
              ),
              validator: (value) => RegExp(r'^[6-9][0-9]{9}$')
                      .hasMatch(value?.trim() ?? '')
                  ? null
                  : 'Enter a valid 10-digit Indian mobile number',
            ),
            const SizedBox(height: 12),
            _services.isEmpty
                ? const Text('No active services are available. Ask the administrator to add services.')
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
            TextFormField(
              controller: _area,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Service area'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter the city or area you serve'
                  : null,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE7E8EF)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Crew capacity', style: TextStyle(fontWeight: FontWeight.w800)),
                        SizedBox(height: 3),
                        Text('Workers you can supply', style: TextStyle(color: Color(0xFF85899A), fontSize: 11)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _crewCapacity > 1
                        ? () => setState(() => _crewCapacity--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  Text('$_crewCapacity', style: const TextStyle(fontWeight: FontWeight.w800)),
                  IconButton(
                    onPressed: _crewCapacity < 100
                        ? () => setState(() => _crewCapacity++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
            ),
            if (auth.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(auth.error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
              ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: auth.isLoading ? null : _submit,
              child: auth.isLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Verify phone and apply'),
            ),
          ],
        ),
      ),
    );
  }
}

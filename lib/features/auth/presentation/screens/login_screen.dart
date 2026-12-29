import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/app_storage.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _mobile = TextEditingController();
  String _countryCode = '+91';
  String _view = 'customer';
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(authProvider.notifier).clearError());
    AppStorage.instance.getPreferredAppView().then((view) {
      if (mounted && (view == 'customer' || view == 'partner')) {
        setState(() => _view = view);
      }
    });
  }

  Future<void> _selectView(String view) async {
    setState(() => _view = view);
    await AppStorage.instance.setPreferredAppView(view);
    ref.read(authProvider.notifier).clearError();
  }

  @override
  void dispose() {
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final mobile = _mobile.text.trim();
    final valid = _countryCode == '+91'
        ? RegExp(r'^[6-9][0-9]{9}$').hasMatch(mobile)
        : RegExp(r'^[0-9]{7,13}$').hasMatch(mobile);
    if (!valid) {
      setState(() => _error = 'Enter a valid mobile number');
      return;
    }
    setState(() => _error = null);
    await AppStorage.instance.setPreferredAppView(_view);
    await ref
        .read(authProvider.notifier)
        .sendLoginOtp(_countryCode, '$_countryCode$mobile');
    if (mounted && ref.read(authProvider).error == null) context.push('/otp');
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => context.go('/welcome'),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
        actions: [
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _view,
              borderRadius: BorderRadius.circular(12),
              items: const [
                DropdownMenuItem(value: 'customer', child: Text('Customer')),
                DropdownMenuItem(value: 'partner', child: Text('Service partner')),
              ],
              onChanged: (value) {
                if (value != null) _selectView(value);
              },
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _view == 'partner' ? 'Service partner sign in' : 'Customer sign in',
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Color(0xFF20223A)),
              ),
              const SizedBox(height: 8),
              Text(
                _view == 'partner'
                    ? 'Log in with your registered partner mobile number.'
                    : 'Log in with your customer mobile number.',
                style: TextStyle(fontSize: 15, color: Color(0xFF85899A)),
              ),
              const SizedBox(height: 32),
              Container(
                height: 58,
                padding: const EdgeInsets.only(left: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _error == null
                        ? const Color(0xFFE7E8EF)
                        : Colors.red,
                  ),
                ),
                child: Row(
                  children: [
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _countryCode,
                        items: const [
                          DropdownMenuItem(value: '+91', child: Text('+91')),
                          DropdownMenuItem(value: '+880', child: Text('+880')),
                          DropdownMenuItem(value: '+1', child: Text('+1')),
                        ],
                        onChanged: (value) =>
                            setState(() => _countryCode = value ?? '+91'),
                      ),
                    ),
                    Container(
                      height: 28,
                      width: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      color: const Color(0xFFE7E8EF),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _mobile,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          filled: false,
                          hintText: 'Mobile number',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              if (auth.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    auth.error!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              const Spacer(),
              ElevatedButton(
                onPressed: auth.isLoading ? null : _submit,
                child: auth.isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Send OTP'),
              ),
              const SizedBox(height: 14),
              Center(
                child: TextButton(
                  onPressed: () => context.go(
                    _view == 'partner' ? '/partner/register' : '/register',
                  ),
                  child: Text(
                    _view == 'partner'
                        ? 'New partner? Apply for an account'
                        : 'New customer? Create an account',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/app_storage.dart';
import '../providers/auth_provider.dart';

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _otpFocusNodes = List.generate(6, (_) => FocusNode());
  Timer? _timer;
  int _seconds = 60;
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final controller in _otpControllers) {
      controller.dispose();
    }
    for (final focusNode in _otpFocusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _seconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_seconds == 0) {
        _timer?.cancel();
        return;
      }
      if (mounted) setState(() => _seconds--);
    });
  }

  Future<void> _resend() async {
    if (_seconds > 0 || ref.read(authProvider).isLoading) return;
    await ref.read(authProvider.notifier).resendOtp();
    _startCountdown();
  }

  Future<void> _verify() async {
    if (_verified) return;
    final otp = _otpControllers.map((controller) => controller.text).join();
    final success = await ref.read(authProvider.notifier).verifyOtp(otp);
    if (!success || !mounted) {
      final auth = ref.read(authProvider);
      if (mounted &&
          auth.flow == AuthFlow.registration &&
          auth.error?.startsWith('An account already exists for this number.') ==
              true) {
        context.pop();
      }
      return;
    }
    _verified = true;
    if (ref.read(authProvider).isAdmin) {
      if (mounted) context.go('/admin');
      return;
    }
    if (ref.read(authProvider).isPartnerApplicationPending) {
      if (mounted) context.go('/partner/pending');
      return;
    }
    final preferredView = await AppStorage.instance.getPreferredAppView();
    if (ref.read(authProvider).isPartner && preferredView == 'partner') {
      if (mounted) context.go('/partner');
      return;
    }
    if (preferredView == 'partner' && !ref.read(authProvider).isPartner) {
      final messenger = ScaffoldMessenger.of(context);
      await ref.read(authProvider.notifier).logout();
      if (mounted) {
        context.go('/welcome');
        messenger.showSnackBar(
          const SnackBar(
            content: Text('This number is not approved for service partner access.'),
          ),
        );
      }
      return;
    }
    final location = await AppStorage.instance.getLocation();
    if (!mounted) return;
    context.go(location != null && location.isNotEmpty ? '/home' : '/location');
  }

  String _mask(String? mobile) {
    if (mobile == null || mobile.length < 4) return 'your mobile number';
    final visible = mobile.substring(mobile.length - 4);
    return '••••••$visible';
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () {
            ref.read(authProvider.notifier).clearError();
            context.pop();
          },
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Verify your number',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF20223A),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter the 6-digit code sent to ${_mask(auth.mobile)}',
                style: const TextStyle(fontSize: 14, color: Color(0xFF85899A)),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [for (int i = 0; i < 6; i++) _buildOtpBox(i)],
              ),
              if (auth.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    auth.error!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
              const SizedBox(height: 18),
              Center(
                child: _seconds > 0
                    ? Text(
                        'Resend OTP in 0:${_seconds.toString().padLeft(2, '0')}',
                        style: const TextStyle(
                          color: Color(0xFF85899A),
                          fontSize: 12,
                        ),
                      )
                    : TextButton(
                        onPressed: _resend,
                        child: const Text('Resend OTP'),
                      ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: auth.isLoading ? null : _verify,
                child: auth.isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Verify and continue'),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () {
                    ref.read(authProvider.notifier).clearError();
                    context.pop();
                  },
                  child: const Text('Change mobile number'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtpBox(int index) {
    return SizedBox(
      width: 52,
      height: 58,
      child: TextField(
        controller: _otpControllers[index],
        focusNode: _otpFocusNodes[index],
        maxLength: 1,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE1E2EA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF635BDB), width: 1.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE1E2EA)),
          ),
        ),
        keyboardType: TextInputType.number,
        onChanged: (value) {
          if (value.length == 1 && index < 5) {
            FocusScope.of(context).requestFocus(_otpFocusNodes[index + 1]);
          } else if (value.isEmpty && index > 0) {
            FocusScope.of(context).requestFocus(_otpFocusNodes[index - 1]);
          }
        },
      ),
    );
  }
}

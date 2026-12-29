import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/storage/app_storage.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  static const primary = Color(0xFF635BDB);

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  String _view = 'customer';

  @override
  void initState() {
    super.initState();
    AppStorage.instance.getPreferredAppView().then((view) {
      if (mounted && (view == 'customer' || view == 'partner')) {
        setState(() => _view = view);
      }
    });
  }

  Future<void> _continue(BuildContext context, String route) async {
    await AppStorage.instance.setPreferredAppView(_view);
    await AppStorage.instance.setOnboardingCompleted(true);
    if (context.mounted) context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const _Brand(),
                          const Spacer(),
                          DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _view,
                              icon: const Icon(Icons.keyboard_arrow_down_rounded),
                              borderRadius: BorderRadius.circular(12),
                              items: const [
                                DropdownMenuItem(
                                  value: 'customer',
                                  child: Text('Customer'),
                                ),
                                DropdownMenuItem(
                                  value: 'partner',
                                  child: Text('Service partner'),
                                ),
                              ],
                              onChanged: (value) async {
                                if (value == null) return;
                                setState(() => _view = value);
                                await AppStorage.instance.setPreferredAppView(value);
                              },
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        width: 250,
                        height: 250,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF1F0FF),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.engineering_rounded,
                          size: 130,
                          color: WelcomeScreen.primary,
                        ),
                      ),
                      const SizedBox(height: 34),
                      const Text(
                        'Build your crew.\nBuild your project.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 32,
                          height: 1.12,
                          color: Color(0xFF20223A),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Request skilled labor for residential, commercial and other projects.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: Color(0xFF85899A),
                        ),
                      ),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: () => _continue(
                          context,
                          _view == 'customer' ? '/register' : '/partner/register',
                        ),
                        child: Text(
                          _view == 'customer'
                              ? 'Get Started'
                              : 'Apply as service partner',
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_view == 'customer')
                        OutlinedButton(
                          onPressed: () => _continue(context, '/login'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            foregroundColor: WelcomeScreen.primary,
                            side: const BorderSide(color: WelcomeScreen.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'I already have an account',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        )
                      else
                        OutlinedButton(
                          onPressed: () => _continue(context, '/login'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                            foregroundColor: WelcomeScreen.primary,
                            side: const BorderSide(color: WelcomeScreen.primary),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Already a partner? Sign in',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.home_repair_service_rounded,
          color: WelcomeScreen.primary,
          size: 30,
        ),
        SizedBox(width: 8),
        Text(
          'Project Workforce',
          style: TextStyle(
            fontSize: 20,
            color: Color(0xFF20223A),
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'app/app.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/location/presentation/providers/location_provider.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: HomeServicesApp()));
}

class LegacyHomeServicesApp extends StatelessWidget {
  const LegacyHomeServicesApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF5B5BD6);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Home Services',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8FC),
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: const Color(0xFF20243A),
          displayColor: const Color(0xFF20243A),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F8FC),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
      ),
      home: const FinalHomePage(),
    );
  }
}

class FinalHomePage extends ConsumerStatefulWidget {
  const FinalHomePage({super.key});

  @override
  ConsumerState<FinalHomePage> createState() => _FinalHomePageState();
}

class _FinalHomePageState extends ConsumerState<FinalHomePage> {
  static const primary = Color(0xFF635BDB);
  int selectedTab = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(locationProvider.notifier).restore());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _locationHeader()),
                  SliverToBoxAdapter(child: _searchBar()),
                  SliverToBoxAdapter(child: _promoBanner()),
                  SliverToBoxAdapter(
                    child: _sectionTitle('Popular service categories'),
                  ),
                  SliverToBoxAdapter(child: _popularCategories()),
                  SliverToBoxAdapter(
                    child: _sectionTitle('Most booked services'),
                  ),
                  SliverToBoxAdapter(child: _mostBooked()),
                  SliverToBoxAdapter(
                    child: _sectionTitle('Recommended professionals'),
                  ),
                  SliverToBoxAdapter(child: _professionals()),
                  SliverToBoxAdapter(child: _sectionTitle('Services near you')),
                  SliverToBoxAdapter(child: _nearYou()),
                  SliverToBoxAdapter(child: _sectionTitle('Deals and offers')),
                  SliverToBoxAdapter(child: _deals()),
                  SliverToBoxAdapter(child: _sectionTitle('Book again')),
                  SliverToBoxAdapter(child: _bookAgain()),
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            ),
            _bottomNavigation(),
          ],
        ),
      ),
    );
  }

  Widget _locationHeader() {
    final customer = ref.watch(authProvider).customer;
    final address = ref.watch(locationProvider).address;
    final locationText = address == null
        ? 'Set your service location'
        : (address.address.isNotEmpty
              ? address.address
              : '${address.city}, ${address.state}');

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 12, 12),
      color: Colors.white,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: Color(0xFFF0EFFC),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: () => context.push('/location'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer == null || customer.name.isEmpty
                        ? 'Home'
                        : 'Hi, ${customer.name.split(' ').first}',
                    style: const TextStyle(
                      color: Color(0xFF20223A),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          locationText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF85899A),
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: Color(0xFF85899A),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: Color(0xFF20223A),
              size: 25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7FA),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFECECF2)),
        ),
        child: const TextField(
          decoration: InputDecoration(
            hintText: 'Search for AC repair, cleaning, salon...',
            hintStyle: TextStyle(color: Color(0xFF85899A), fontSize: 13),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: Color(0xFF20223A),
              size: 22,
            ),
            suffixIcon: Icon(
              Icons.tune_rounded,
              color: Color(0xFF635BDB),
              size: 20,
            ),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
    );
  }

  Widget _promoBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Container(
        height: 158,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [Color(0xFF272A69), Color(0xFF6C68D9)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A5B57C8),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: -28,
              top: -32,
              child: _circle(150, Colors.white.withValues(alpha: 0.07)),
            ),
            Positioned(
              right: 56,
              bottom: -54,
              child: _circle(112, Colors.white.withValues(alpha: 0.06)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 145, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'HOME SERVICES',
                    style: TextStyle(
                      color: Color(0xFFE5E4FF),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Flat 30% off\non every booking',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: primary,
                      elevation: 0,
                      minimumSize: const Size(92, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Explore now',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Positioned(
              right: 12,
              bottom: 8,
              child: Icon(
                Icons.cleaning_services_rounded,
                size: 118,
                color: Color(0xFFF7DDAF),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circle(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Color(0xFF20223A),
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(foregroundColor: primary),
            child: const Text(
              'See all',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _popularCategories() {
    final data = const [
      (Icons.ac_unit_rounded, 'AC Repair', Color(0xFFEAF6F8)),
      (Icons.handyman_rounded, 'Carpenter', Color(0xFFF1EDF9)),
      (Icons.cleaning_services_rounded, 'Cleaning', Color(0xFFFFF1E4)),
      (Icons.electrical_services_rounded, 'Electrician', Color(0xFFFFF7DB)),
      (Icons.plumbing_rounded, 'Plumbing', Color(0xFFEAF1FF)),
      (Icons.format_paint_rounded, 'Painting', Color(0xFFFCEAF3)),
    ];
    return SizedBox(
      height: 104,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: data.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, index) {
          final item = data[index];
          return SizedBox(
            width: 82,
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: item.$3,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(item.$1, color: primary, size: 30),
                ),
                const SizedBox(height: 8),
                Text(
                  item.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF20223A),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _mostBooked() {
    final data = const [
      (
        'Bathroom cleaning',
        'Deep clean • 2 hrs',
        '₹499',
        Icons.bathtub_rounded,
        Color(0xFFEDEAFB),
      ),
      (
        'AC repair',
        '1 AC • Inspection',
        '₹399',
        Icons.ac_unit_rounded,
        Color(0xFFE6F2F8),
      ),
      (
        'Sofa cleaning',
        'Steam clean • 2 seats',
        '₹599',
        Icons.weekend_rounded,
        Color(0xFFFFEFD8),
      ),
    ];
    return SizedBox(
      height: 218,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: data.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, index) {
          final item = data[index];
          return Container(
            width: 172,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFECECF2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 118,
                  decoration: BoxDecoration(
                    color: item.$5,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      item.$4,
                      size: 68,
                      color: const Color(0xFF5D7183),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF20223A),
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF85899A),
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Starts at ${item.$3}',
                        style: const TextStyle(
                          color: Color(0xFF20223A),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _professionals() {
    final data = const [
      ('Arman Hossain', 'Cleaning expert', '4.92', '12 yrs', Color(0xFFBFD9D8)),
      ('Rahul Ahmed', 'Electrician', '4.87', '8 yrs', Color(0xFFD9D2C2)),
      (
        'Nabila Khan',
        'Beauty professional',
        '4.96',
        '10 yrs',
        Color(0xFFE4CFC7),
      ),
    ];
    return SizedBox(
      height: 112,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: data.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, index) {
          final item = data[index];
          return Container(
            width: 226,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFECECF2)),
            ),
            child: Row(
              children: [
                Container(
                  width: 68,
                  decoration: BoxDecoration(
                    color: item.$5,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    size: 48,
                    color: Color(0xFF61677A),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        item.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF20223A),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF85899A),
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            size: 15,
                            color: Color(0xFFF4B740),
                          ),
                          Text(
                            item.$3,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '• ${item.$4} exp',
                            style: const TextStyle(
                              color: Color(0xFF85899A),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _nearYou() {
    final data = const [
      ('Home sanitization', '1.2 km away', '₹799', Icons.sanitizer_rounded),
      ('Water tank cleaning', '2.4 km away', '₹999', Icons.water_drop_rounded),
      ('Full home cleaning', '3.1 km away', '₹1,499', Icons.home_work_rounded),
    ];
    return SizedBox(
      height: 100,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: data.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, index) {
          final item = data[index];
          return Container(
            width: 210,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFECECF2)),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F0FC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.$4, color: primary, size: 26),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        item.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF20223A),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.$2,
                        style: const TextStyle(
                          color: Color(0xFF85899A),
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.$3,
                        style: TextStyle(
                          color: primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _deals() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        height: 104,
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFF2D9), Color(0xFFFFF8EA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFFE6AE)),
        ),
        child: const Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'First booking offer',
                    style: TextStyle(
                      color: Color(0xFF8B5A20),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Get 20% OFF up to ₹300',
                    style: TextStyle(
                      color: Color(0xFF20223A),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Use code: WELCOME20',
                    style: TextStyle(color: Color(0xFF85899A), fontSize: 10),
                  ),
                ],
              ),
            ),
            CircleAvatar(
              radius: 32,
              backgroundColor: Colors.white,
              child: Icon(
                Icons.local_offer_rounded,
                color: Color(0xFFE79B38),
                size: 30,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bookAgain() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECECF2)),
      ),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1F5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.bathtub_rounded,
              color: Color(0xFF647D8C),
              size: 36,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Premium bathroom cleaning',
                  style: TextStyle(
                    color: Color(0xFF20223A),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Completed on 28 Nov',
                  style: TextStyle(color: Color(0xFF85899A), fontSize: 10),
                ),
                SizedBox(height: 8),
                Text(
                  '₹499',
                  style: TextStyle(
                    color: Color(0xFF20223A),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(74, 38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Book',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomNavigation() {
    final items = const [
      (Icons.home_rounded, 'Home'),
      (Icons.grid_view_rounded, 'Categories'),
      (Icons.shopping_bag_outlined, 'Bookings'),
      (Icons.person_outline_rounded, 'Profile'),
    ];
    return Container(
      height: 72,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFECECF2))),
      ),
      child: Row(
        children: List.generate(items.length, (index) {
          final selected = selectedTab == index;
          return Expanded(
            child: InkWell(
              onTap: () {
                if (index == 3) {
                  context.push('/profile');
                } else {
                  setState(() => selectedTab = index);
                }
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    items[index].$1,
                    size: 23,
                    color: selected ? primary : const Color(0xFFA1A4AF),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    items[index].$2,
                    style: TextStyle(
                      fontSize: 10,
                      color: selected ? primary : const Color(0xFFA1A4AF),
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _DecorCircle extends StatelessWidget {
  const _DecorCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 118,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F1F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFEEEEFC),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: const Color(0xFF5B5BD6), size: 21),
          ),
          const Spacer(),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(color: Color(0xFF81869A), fontSize: 10),
          ),
        ],
      ),
    );
  }
}

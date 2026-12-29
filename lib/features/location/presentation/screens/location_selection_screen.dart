import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/address_model.dart';
import '../providers/location_provider.dart';

class LocationSelectionScreen extends ConsumerStatefulWidget {
  const LocationSelectionScreen({super.key});

  @override
  ConsumerState<LocationSelectionScreen> createState() =>
      _LocationSelectionScreenState();
}

class _LocationSelectionScreenState
    extends ConsumerState<LocationSelectionScreen> {
  final _search = TextEditingController();
  final _house = TextEditingController();
  final _street = TextEditingController();
  final _landmark = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _pin = TextEditingController();
  final _customLabel = TextEditingController();
  final _mapController = MapController();
  String _label = 'Home';

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(locationProvider.notifier).restore();
      if (ref.read(locationProvider).address == null) {
        await ref.read(locationProvider.notifier).useCurrentLocation();
      }
      _syncFields();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _house.dispose();
    _street.dispose();
    _landmark.dispose();
    _city.dispose();
    _state.dispose();
    _pin.dispose();
    _customLabel.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _syncFields() {
    final address = ref.read(locationProvider).address;
    if (address == null) return;
    _house.text = address.house;
    _street.text = address.street;
    _landmark.text = address.landmark;
    _city.text = address.city;
    _state.text = address.state;
    _pin.text = address.pinCode;
    if (address.label == 'Home' ||
        address.label == 'Office' ||
        address.label == 'Work') {
      _label = address.label == 'Work' ? 'Office' : address.label;
      _customLabel.clear();
    } else {
      _label = 'Other';
      _customLabel.text = address.label == 'Other' ? '' : address.label;
    }
  }

  Future<void> _selectAt(double latitude, double longitude) async {
    await ref
        .read(locationProvider.notifier)
        .updateFromCoordinates(latitude, longitude);
    _mapController.move(LatLng(latitude, longitude), 16);
    _syncFields();
  }

  Future<void> _useSavedAddress(ServiceAddress address) async {
    await ref.read(locationProvider.notifier).selectAddress(address);
    if (mounted) context.go('/home');
  }

  Future<void> _editSavedAddress(ServiceAddress address) async {
    await ref.read(locationProvider.notifier).selectAddress(address);
    if (!mounted) return;
    setState(_syncFields);
    _mapController.move(LatLng(address.latitude, address.longitude), 16);
  }

  Future<void> _confirm() async {
    final location = ref.read(locationProvider);
    final current = location.address;
    if (current == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select or enter a service location first'),
        ),
      );
      return;
    }
    if (_house.text.trim().isEmpty ||
        _street.text.trim().isEmpty ||
        _city.text.trim().isEmpty ||
        _pin.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('House, street, city and PIN code are required'),
        ),
      );
      return;
    }
    if (_label == 'Other' && _customLabel.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a name for this address')),
      );
      return;
    }

    final address = ServiceAddress(
      id: current.id,
      isDefault: current.isDefault,
      label: _label == 'Other' ? _customLabel.text.trim() : _label,
      address:
          '${_house.text.trim()}, ${_street.text.trim()}, ${_city.text.trim()} ${_pin.text.trim()}'
              .trim(),
      house: _house.text.trim(),
      street: _street.text.trim(),
      landmark: _landmark.text.trim(),
      city: _city.text.trim(),
      state: _state.text.trim(),
      pinCode: _pin.text.trim(),
      latitude: current.latitude,
      longitude: current.longitude,
    );
    await ref.read(locationProvider.notifier).confirm(address);
    final saveError = ref.read(locationProvider).error;
    if (saveError != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(saveError)),
        );
      }
      return;
    }
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final location = ref.watch(locationProvider);
    final address = location.address;
    final center = address == null
        ? const LatLng(23.8103, 90.4125)
        : LatLng(address.latitude, address.longitude);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Save project address',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        leading: IconButton(
          onPressed: () => context.go('/home'),
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                      child: TextField(
                        controller: _search,
                        decoration: const InputDecoration(
                          hintText: 'Search an area, street or landmark',
                          prefixIcon: Icon(Icons.search_rounded),
                          suffixIcon: Icon(Icons.my_location_rounded),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 230,
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: 15,
                          onTap: (_, point) =>
                              _selectAt(point.latitude, point.longitude),
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName:
                                'com.example.home_services_app',
                          ),
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: center,
                                width: 48,
                                height: 48,
                                child: const Icon(
                                  Icons.location_pin,
                                  size: 48,
                                  color: Color(0xFF635BDB),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: OutlinedButton.icon(
                        onPressed: ref
                            .read(locationProvider.notifier)
                            .useCurrentLocation,
                        icon: const Icon(Icons.my_location_rounded),
                        label: const Text('Use current location'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          foregroundColor: const Color(0xFF635BDB),
                        ),
                      ),
                    ),
                    if (location.error != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF2F0),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                color: Colors.redAccent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  location.error!,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              TextButton(
                                onPressed: ref
                                    .read(locationProvider.notifier)
                                    .openSettings,
                                child: const Text('Settings'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (location.isLoading)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (location.addresses.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.fromLTRB(20, 14, 20, 8),
                        child: Text(
                          'Your saved addresses',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      ...location.addresses.map(
                        (savedAddress) => Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                          child: _SavedAddressCard(
                            address: savedAddress,
                            isSelected: address?.id == savedAddress.id,
                            onUse: () => _useSavedAddress(savedAddress),
                            onEdit: () => _editSavedAddress(savedAddress),
                          ),
                        ),
                      ),
                    ],
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Save address as',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(value: 'Home', label: Text('Home')),
                              ButtonSegment(value: 'Office', label: Text('Office')),
                              ButtonSegment(
                                value: 'Other',
                                label: Text('Other'),
                              ),
                            ],
                            selected: {_label},
                            onSelectionChanged: (value) =>
                                setState(() => _label = value.first),
                          ),
                        ],
                      ),
                    ),
                    if (_label == 'Other')
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: TextField(
                          controller: _customLabel,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Address name',
                            hintText: 'For example, Site 2 or Parents’ home',
                            prefixIcon: Icon(Icons.bookmark_outline_rounded),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            ref.read(locationProvider.notifier).startNewAddress();
                            setState(() {
                              _house.clear();
                              _street.clear();
                              _landmark.clear();
                              _city.clear();
                              _state.clear();
                              _pin.clear();
                              _customLabel.clear();
                              _label = 'Home';
                            });
                          },
                          icon: const Icon(Icons.add_location_alt_outlined),
                          label: const Text('Add another address'),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          TextField(
                            controller: _house,
                            decoration: const InputDecoration(
                              labelText: 'House / Flat number',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _street,
                            decoration: const InputDecoration(
                              labelText: 'Street / Locality',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _landmark,
                            decoration: const InputDecoration(
                              labelText: 'Landmark (optional)',
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _city,
                                  decoration: const InputDecoration(
                                    labelText: 'City',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _state,
                                  decoration: const InputDecoration(
                                    labelText: 'State',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _pin,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: const InputDecoration(
                              labelText: 'PIN code',
                              counterText: '',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              color: Colors.white,
              child: ElevatedButton(
                onPressed: location.isLoading ? null : _confirm,
                child: const Text('Save address'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedAddressCard extends StatelessWidget {
  const _SavedAddressCard({
    required this.address,
    required this.isSelected,
    required this.onUse,
    required this.onEdit,
  });

  final ServiceAddress address;
  final bool isSelected;
  final VoidCallback onUse;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF635BDB)
              : const Color(0xFFECECF2),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                address.label == 'Home'
                    ? Icons.home_outlined
                    : address.label == 'Office' || address.label == 'Work'
                    ? Icons.business_outlined
                    : Icons.location_on_outlined,
                color: const Color(0xFF635BDB),
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  address.label,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (address.isDefault)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0EFFC),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Default',
                    style: TextStyle(
                      color: Color(0xFF635BDB),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 28),
            child: Text(
              address.address,
              style: const TextStyle(
                color: Color(0xFF85899A),
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: onEdit, child: const Text('Edit')),
              const SizedBox(width: 4),
              FilledButton.tonal(onPressed: onUse, child: const Text('Use address')),
            ],
          ),
        ],
      ),
    );
  }
}

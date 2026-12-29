import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/storage/app_storage.dart';
import '../../domain/address_model.dart';

class LocationState {
  const LocationState({
    this.isLoading = false,
    this.error,
    this.address,
    this.addresses = const [],
  });
  final bool isLoading;
  final String? error;
  final ServiceAddress? address;
  final List<ServiceAddress> addresses;

  LocationState copyWith({
    bool? isLoading,
    String? error,
    ServiceAddress? address,
    List<ServiceAddress>? addresses,
  }) => LocationState(
    isLoading: isLoading ?? this.isLoading,
    error: error,
    address: address ?? this.address,
    addresses: addresses ?? this.addresses,
  );
}

class LocationNotifier extends Notifier<LocationState> {
  @override
  LocationState build() => const LocationState();

  Future<void> restore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('customers')
            .doc(user.uid)
            .collection('addresses')
            .get();
        final addresses = snapshot.docs
            .map((doc) => ServiceAddress.fromJson({...doc.data(), 'id': doc.id}))
            .toList();
        addresses.sort((a, b) {
          if (a.isDefault == b.isDefault) return a.label.compareTo(b.label);
          return a.isDefault ? -1 : 1;
        });
        final cachedJson = await AppStorage.instance.getLocation();
        final cachedAddress = cachedJson == null || cachedJson.isEmpty
            ? null
            : ServiceAddress.fromJson(
                jsonDecode(cachedJson) as Map<String, dynamic>,
              );
        ServiceAddress? selected;
        if (cachedAddress?.id != null) {
          for (final savedAddress in addresses) {
            if (savedAddress.id == cachedAddress!.id) {
              selected = savedAddress;
              break;
            }
          }
        }
        if (selected == null) {
          for (final savedAddress in addresses) {
            if (savedAddress.isDefault) {
              selected = savedAddress;
              break;
            }
          }
        }
        if (selected == null && addresses.isNotEmpty) {
          selected = addresses.first;
        }
        if (selected != null) {
          await AppStorage.instance.saveLocation(jsonEncode(selected.toJson()));
        }
        state = state.copyWith(addresses: addresses, address: selected);
        if (selected != null) {
          return;
        }
        if (cachedAddress != null) {
          state = state.copyWith(address: cachedAddress);
          return;
        }
      } catch (_) {
        // Use the locally cached address if Firestore is unavailable.
      }
    }
    final json = await AppStorage.instance.getLocation();
    if (json == null || json.isEmpty) return;
    state = state.copyWith(
      address: ServiceAddress.fromJson(
        jsonDecode(json) as Map<String, dynamic>,
      ),
    );
  }

  Future<void> selectAddress(ServiceAddress address) async {
    state = state.copyWith(address: address, error: null);
    await AppStorage.instance.saveLocation(jsonEncode(address.toJson()));
  }

  Future<void> useCurrentLocation() async {
    state = state.copyWith(isLoading: true, error: null);
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      state = state.copyWith(
        isLoading: false,
        error: 'Location services are turned off. You can enter an address manually.',
      );
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied)
      permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) {
      state = state.copyWith(
        isLoading: false,
        error: 'Location permission was denied. You can enter an address manually.',
      );
      return;
    }
    if (permission == LocationPermission.deniedForever) {
      state = state.copyWith(
        isLoading: false,
        error: 'Location access is blocked. Open settings or enter an address manually.',
      );
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      await updateFromCoordinates(position.latitude, position.longitude);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Unable to get your current location. Please enter it manually.',
      );
    }
  }

  Future<void> updateFromCoordinates(double latitude, double longitude) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(
        latitude,
        longitude,
      );
      final place = placemarks.isNotEmpty ? placemarks.first : null;
      final street = place?.street ?? '';
      final subLocality = place?.subLocality ?? '';
      final locality = place?.locality ?? '';
      final addressParts = <String>[];
      if (street.isNotEmpty) addressParts.add(street);
      if (subLocality.isNotEmpty) addressParts.add(subLocality);
      if (locality.isNotEmpty) addressParts.add(locality);
      final address = ServiceAddress(
        label: 'Home',
        address: addressParts.join(', '),
        house: '',
        street: place?.street ?? place?.subLocality ?? '',
        landmark: '',
        city: place?.locality ?? place?.subAdministrativeArea ?? '',
        state: place?.administrativeArea ?? '',
        pinCode: place?.postalCode ?? '',
        latitude: latitude,
        longitude: longitude,
      );
      state = state.copyWith(isLoading: false, address: address);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        address: ServiceAddress(
          label: 'Home',
          address: 'Selected map location',
          house: '',
          street: '',
          landmark: '',
          city: '',
          state: '',
          pinCode: '',
          latitude: latitude,
          longitude: longitude,
        ),
      );
    }
  }

  Future<void> confirm(ServiceAddress address) async {
    state = state.copyWith(isLoading: true, error: null);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      state = state.copyWith(
        isLoading: false,
        error: 'Sign in to save your address to your account.',
      );
      return;
    }

    try {
      final firestore = FirebaseFirestore.instance;
      final customerRef = firestore.collection('customers').doc(user.uid);
      final addressRef = address.id == null
          ? customerRef.collection('addresses').doc()
          : customerRef.collection('addresses').doc(address.id);
      final savedAddress = await firestore.runTransaction<ServiceAddress>((transaction) async {
        final customerSnapshot = await transaction.get(customerRef);
        final defaultAddressId = customerSnapshot.data()?['defaultAddressId'] as String?;
        final makeDefault = address.isDefault ||
            defaultAddressId == null ||
            defaultAddressId.isEmpty;
        final result = ServiceAddress(
          id: addressRef.id,
          isDefault: makeDefault,
          label: address.label,
          address: address.address,
          house: address.house,
          street: address.street,
          landmark: address.landmark,
          city: address.city,
          state: address.state,
          pinCode: address.pinCode,
          latitude: address.latitude,
          longitude: address.longitude,
        );
        transaction.set(addressRef, {
          ...result.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
          if (address.id == null) 'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        if (makeDefault) {
          transaction.set(customerRef, {
            'defaultAddressId': addressRef.id,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
        return result;
      });
      await AppStorage.instance.saveLocation(jsonEncode(savedAddress.toJson()));
      final addresses = [...state.addresses];
      final existingIndex = addresses.indexWhere(
        (saved) => saved.id == savedAddress.id,
      );
      if (existingIndex == -1) {
        addresses.add(savedAddress);
      } else {
        addresses[existingIndex] = savedAddress;
      }
      addresses.sort((a, b) {
        if (a.isDefault == b.isDefault) return a.label.compareTo(b.label);
        return a.isDefault ? -1 : 1;
      });
      state = state.copyWith(
        isLoading: false,
        address: savedAddress,
        addresses: addresses,
      );
    } on FirebaseException catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: switch (error.code) {
          'permission-denied' => 'Address save was denied. Check your Firestore security rules.',
          'failed-precondition' => 'Cloud Firestore is not set up yet for this Firebase project.',
          _ => 'Could not save your address. Check your connection and try again.',
        },
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not save your address. Please try again.',
      );
    }
  }

  void startNewAddress() {
    final current = state.address;
    state = LocationState(
      addresses: state.addresses,
      address: current == null
          ? null
          : ServiceAddress(
              label: 'Home',
              address: '',
              house: '',
              street: '',
              landmark: '',
              city: '',
              state: '',
              pinCode: '',
              latitude: current.latitude,
              longitude: current.longitude,
            ),
    );
  }

  Future<void> openSettings() async => openAppSettings();
}

final locationProvider = NotifierProvider<LocationNotifier, LocationState>(
  LocationNotifier.new,
);

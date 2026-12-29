import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/app_storage.dart';
import '../../domain/auth_models.dart';

enum AuthFlow { none, registration, partnerRegistration, login }

class AuthState {
  const AuthState({
    this.isLoading = false,
    this.error,
    this.flow = AuthFlow.none,
    this.mobile,
    this.countryCode = '+91',
    this.registration,
    this.partnerRegistration,
    this.customer,
    this.isAdmin = false,
    this.isPartner = false,
    this.isPartnerApplicationPending = false,
  });

  final bool isLoading;
  final String? error;
  final AuthFlow flow;
  final String? mobile;
  final String? countryCode;
  final RegistrationDetails? registration;
  final PartnerRegistrationDetails? partnerRegistration;
  final CustomerProfile? customer;
  final bool isAdmin;
  final bool isPartner;
  final bool isPartnerApplicationPending;

  AuthState copyWith({
    bool? isLoading,
    String? error,
    AuthFlow? flow,
    String? mobile,
    String? countryCode,
    RegistrationDetails? registration,
    PartnerRegistrationDetails? partnerRegistration,
    CustomerProfile? customer,
    bool? isAdmin,
    bool? isPartner,
    bool? isPartnerApplicationPending,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      flow: flow ?? this.flow,
      mobile: mobile ?? this.mobile,
      countryCode: countryCode ?? this.countryCode,
      registration: registration ?? this.registration,
      partnerRegistration: partnerRegistration ?? this.partnerRegistration,
      customer: customer ?? this.customer,
      isAdmin: isAdmin ?? this.isAdmin,
      isPartner: isPartner ?? this.isPartner,
      isPartnerApplicationPending:
          isPartnerApplicationPending ?? this.isPartnerApplicationPending,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  String? _verificationId;
  int? _resendToken;
  bool? _autoVerificationWasNewUser;

  @override
  AuthState build() => const AuthState();

  void clearError() => state = state.copyWith(error: null);

  Future<void> sendRegistrationOtp(RegistrationDetails details) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      flow: AuthFlow.registration,
      registration: details,
      mobile: details.mobile,
      isAdmin: false,
      isPartner: false,
    );
    await _sendPhoneCode(details.mobile);
  }

  Future<void> sendPartnerRegistrationOtp(
    PartnerRegistrationDetails details,
  ) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      flow: AuthFlow.partnerRegistration,
      partnerRegistration: details,
      mobile: details.mobile,
      isAdmin: false,
      isPartner: false,
      isPartnerApplicationPending: false,
    );
    await _sendPhoneCode(details.mobile);
  }

  Future<void> sendLoginOtp(String countryCode, String mobile) async {
    state = state.copyWith(
      isLoading: true,
      error: null,
      flow: AuthFlow.login,
      mobile: mobile,
      countryCode: countryCode,
      isAdmin: false,
      isPartner: false,
    );
    await _sendPhoneCode(mobile);
  }

  Future<void> _sendPhoneCode(String phoneNumber) async {
    _autoVerificationWasNewUser = null;
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        forceResendingToken: _resendToken,
        verificationCompleted: (credential) async {
          try {
            final result = await FirebaseAuth.instance.signInWithCredential(
              credential,
            );
            _autoVerificationWasNewUser =
                result.additionalUserInfo?.isNewUser;
            _verificationId = credential.verificationId ?? _verificationId;
          } on FirebaseAuthException catch (error) {
            state = state.copyWith(isLoading: false, error: _message(error));
          }
        },
        verificationFailed: (error) {
          state = state.copyWith(isLoading: false, error: _message(error));
        },
        codeSent: (verificationId, resendToken) {
          _verificationId = verificationId;
          _resendToken = resendToken;
          state = state.copyWith(isLoading: false);
        },
        codeAutoRetrievalTimeout: (verificationId) {
          _verificationId = verificationId;
          if (state.isLoading) state = state.copyWith(isLoading: false);
        },
      );
    } on FirebaseAuthException catch (error) {
      state = state.copyWith(isLoading: false, error: _message(error));
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not send the verification code. Check your connection and try again.',
      );
    }
  }

  String _message(FirebaseAuthException error) => switch (error.code) {
    'invalid-phone-number' => 'Enter a valid phone number including country code.',
    'too-many-requests' => 'Too many attempts. Please wait and try again later.',
    'quota-exceeded' => 'SMS limit reached. Please try again later.',
    'operation-not-allowed' => 'Phone sign-in is not enabled in Firebase yet.',
    'app-not-authorized' => 'This app is not authorized for Firebase phone sign-in.',
    _ => error.message ?? 'Could not send the verification code. Please try again.',
  };

  Future<void> resendOtp() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);
    if (state.mobile == null) {
      state = state.copyWith(isLoading: false, error: 'No phone number to verify.');
      return;
    }
    await _sendPhoneCode(state.mobile!);
  }

  Future<bool> verifyOtp(String otp) async {
    if (otp.length != 6) {
      state = state.copyWith(error: 'Enter the complete 6-digit OTP');
      return false;
    }
    if (state.isLoading) return false;

    state = state.copyWith(isLoading: true, error: null);
    final verificationId = _verificationId;
    if (verificationId == null) {
      state = state.copyWith(isLoading: false, error: 'Request a new code and try again.');
      return false;
    }
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otp,
      );
      final result = await FirebaseAuth.instance.signInWithCredential(credential);
      final isNewFirebaseUser =
          _autoVerificationWasNewUser ?? result.additionalUserInfo?.isNewUser;
      final registration = state.registration;
      final firebaseUser = result.user;
      if (firebaseUser == null) {
        state = state.copyWith(isLoading: false, error: 'Phone verification failed. Please try again.');
        return false;
      }
      final customerRef = FirebaseFirestore.instance
          .collection('customers')
          .doc(firebaseUser.uid);
      final existingCustomer = await customerRef.get();
      final partnerRef = FirebaseFirestore.instance
          .collection('partners')
          .doc(firebaseUser.uid);
      final existingPartner = await partnerRef.get();
      final tokenResult = await firebaseUser.getIdTokenResult(true);
      final isAdmin = tokenResult.claims?['admin'] == true;
      final isPartner = tokenResult.claims?['partner'] == true ||
          existingPartner.data()?['status'] == 'approved';
      final preferredView = await AppStorage.instance.getPreferredAppView();
      final verifiedPhone = firebaseUser.phoneNumber ?? state.mobile ?? '';
      final inviteRef = verifiedPhone.isEmpty
          ? null
          : FirebaseFirestore.instance
                .collection('partnerInvites')
                .doc(verifiedPhone);
      Map<String, dynamic>? inviteData;
      if (inviteRef != null) {
        try {
          inviteData = (await inviteRef.get()).data();
        } on FirebaseException catch (error) {
          // Older deployed rules may not include partner invitations yet.
          if (error.code != 'permission-denied') rethrow;
        }
      }
      final hasInvite = inviteData?['status'] == 'invited';
      late final CustomerProfile customer;

      if (!isAdmin && existingCustomer.exists && existingPartner.exists) {
        await FirebaseAuth.instance.signOut();
        await AppStorage.instance.clearSession();
        state = state.copyWith(
          isLoading: false,
          error: 'This number is linked to both a customer and partner profile. Please contact support to resolve the duplicate account.',
        );
        return false;
      }

      if (state.flow == AuthFlow.registration &&
          (existingPartner.exists || isPartner || hasInvite)) {
        await FirebaseAuth.instance.signOut();
        state = state.copyWith(
          isLoading: false,
          error: 'This number is invited or registered as a service partner. Switch to Service partner to log in.',
        );
        return false;
      }

      if (state.flow == AuthFlow.partnerRegistration &&
          existingCustomer.exists) {
        await FirebaseAuth.instance.signOut();
        state = state.copyWith(
          isLoading: false,
          error: 'This number is already registered as a customer. Use the customer account or register with another number.',
        );
        return false;
      }

      if (state.flow == AuthFlow.login && !isAdmin) {
        if (preferredView == 'partner' &&
            !existingPartner.exists &&
            !isPartner &&
            !hasInvite) {
          await FirebaseAuth.instance.signOut();
          state = state.copyWith(
            isLoading: false,
            error: existingCustomer.exists
                ? 'This number is registered as a customer. Switch to Customer to log in.'
                : 'No service partner account exists for this number. Register as a partner first.',
          );
          return false;
        }
        if (preferredView != 'partner' &&
            (existingPartner.exists || isPartner || hasInvite)) {
          await FirebaseAuth.instance.signOut();
          state = state.copyWith(
            isLoading: false,
            error: 'This number is registered as a service partner. Switch to Service partner to log in.',
          );
          return false;
        }
      }

      final wantsPartner = state.flow == AuthFlow.partnerRegistration ||
          (state.flow == AuthFlow.login && preferredView == 'partner');
      if (wantsPartner && hasInvite && !existingPartner.exists) {
        if (existingCustomer.exists) {
          await FirebaseAuth.instance.signOut();
          state = state.copyWith(
            isLoading: false,
            error: 'This number already has a customer account and cannot be used for a partner account.',
          );
          return false;
        }
        final partnerData = <String, dynamic>{
          'id': firebaseUser.uid,
          'contactName': inviteData?['contactName'] ?? '',
          'businessName': inviteData?['businessName'] ?? '',
          'email': inviteData?['email'] ?? '',
          'mobile': verifiedPhone,
          'trade': inviteData?['trade'] ?? '',
          'serviceId': inviteData?['serviceId'] ?? '',
          'crewCapacity': inviteData?['crewCapacity'] ?? 1,
          'serviceArea': inviteData?['serviceArea'] ?? '',
          'status': 'approved',
          'createdAt': inviteData?['createdAt'] ?? FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };
        await FirebaseFirestore.instance.runTransaction((transaction) async {
          final currentInvite = await transaction.get(inviteRef!);
          if (currentInvite.data()?['status'] != 'invited') {
            throw StateError('This partner invitation has already been used.');
          }
          transaction.set(partnerRef, partnerData);
          transaction.update(inviteRef, {
            'status': 'claimed',
            'claimedBy': firebaseUser.uid,
            'claimedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });
        await firebaseUser.updateDisplayName(
          (partnerData['businessName'] as String).trim(),
        );
        await AppStorage.instance.saveSession(
          token: tokenResult.token ?? await firebaseUser.getIdToken() ?? '',
          customerJson: '',
        );
        await AppStorage.instance.setOnboardingCompleted(true);
        state = const AuthState(isPartner: true);
        return true;
      }

      if (state.flow == AuthFlow.login && (isAdmin || isPartner)) {
        final data = existingCustomer.data();
        final adminProfile = existingCustomer.exists && data != null
            ? CustomerProfile.fromJson({...data, 'id': firebaseUser.uid})
            : null;
        await AppStorage.instance.saveSession(
          token: tokenResult.token ?? await firebaseUser.getIdToken() ?? '',
          customerJson: adminProfile == null
              ? ''
              : jsonEncode(adminProfile.toJson()),
        );
        await AppStorage.instance.setOnboardingCompleted(true);
        state = AuthState(
          customer: adminProfile,
          isAdmin: isAdmin,
          isPartner: isPartner,
        );
        return true;
      }

      if (state.flow == AuthFlow.login &&
          existingPartner.data()?['status'] == 'pending') {
        final data = existingCustomer.data();
        final profile = existingCustomer.exists && data != null
            ? CustomerProfile.fromJson({...data, 'id': firebaseUser.uid})
            : null;
        await AppStorage.instance.saveSession(
          token: tokenResult.token ?? await firebaseUser.getIdToken() ?? '',
          customerJson: profile == null ? '' : jsonEncode(profile.toJson()),
        );
        await AppStorage.instance.setOnboardingCompleted(true);
        state = AuthState(
          customer: profile,
          isPartnerApplicationPending: true,
        );
        return true;
      }

      if (state.flow == AuthFlow.partnerRegistration) {
        final details = state.partnerRegistration;
        if (existingPartner.exists || details == null) {
          state = state.copyWith(
            isLoading: false,
            error: existingPartner.data()?['status'] == 'approved'
                ? 'This number already has an approved partner account. Please sign in.'
                : 'A partner application already exists for this number.',
          );
          return false;
        }
        final partnerData = {
          'id': firebaseUser.uid,
          'contactName': details.contactName,
          'businessName': details.businessName,
          'email': details.email,
          'mobile': firebaseUser.phoneNumber ?? details.mobile,
          'trade': details.trade,
          'serviceId': details.serviceId,
          'crewCapacity': details.crewCapacity,
          'serviceArea': details.serviceArea,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };
        await partnerRef.set(partnerData);
        await firebaseUser.updateDisplayName(details.businessName);
        final customerData = existingCustomer.data();
        final profile = existingCustomer.exists && customerData != null
            ? CustomerProfile.fromJson({
                ...customerData,
                'id': firebaseUser.uid,
              })
            : null;
        await AppStorage.instance.saveSession(
          token: tokenResult.token ?? await firebaseUser.getIdToken() ?? '',
          customerJson: profile == null ? '' : jsonEncode(profile.toJson()),
        );
        await AppStorage.instance.setOnboardingCompleted(true);
        state = AuthState(
          customer: profile,
          isPartnerApplicationPending: true,
        );
        return true;
      }

      if (state.flow == AuthFlow.registration && existingCustomer.exists) {
        await FirebaseAuth.instance.signOut();
        state = state.copyWith(
          isLoading: false,
          error: 'An account already exists for this number. Please log in instead.',
        );
        return false;
      }

      if (state.flow == AuthFlow.login) {
        if (!existingCustomer.exists) {
          await FirebaseAuth.instance.signOut();
          state = state.copyWith(
            isLoading: false,
            error: isNewFirebaseUser == true
                ? 'No account exists for this number. Please create an account first.'
                : 'We could not find a saved profile for this number. Please contact support.',
          );
          return false;
        }
        final data = existingCustomer.data() ?? <String, dynamic>{};
        final savedPhone = data['mobile']?.toString() ?? '';
        final verifiedPhone = firebaseUser.phoneNumber ?? state.mobile ?? '';
        if (savedPhone.isNotEmpty && savedPhone != verifiedPhone) {
          await FirebaseAuth.instance.signOut();
          state = state.copyWith(
            isLoading: false,
            error: 'The saved profile does not match this phone number. Please contact support.',
          );
          return false;
        }
        customer = CustomerProfile.fromJson({
          ...data,
          'id': firebaseUser.uid,
          if (savedPhone.isEmpty) 'mobile': verifiedPhone,
        });
      } else {
        customer = CustomerProfile(
          id: firebaseUser.uid,
          name: registration?.name ?? firebaseUser.displayName ?? '',
          email: registration?.email ?? firebaseUser.email ?? '',
          mobile: firebaseUser.phoneNumber ?? state.mobile ?? '',
        );
        await customerRef.set({
          ...customer.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
          if (!existingCustomer.exists) 'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await AppStorage.instance.saveSession(
        token: await firebaseUser.getIdToken() ?? '',
        customerJson: jsonEncode(customer.toJson()),
      );
      await AppStorage.instance.setOnboardingCompleted(true);
      state = state.copyWith(isLoading: false, customer: customer);
      return true;
    } on FirebaseAuthException catch (error) {
      state = state.copyWith(isLoading: false, error: switch (error.code) {
        'invalid-verification-code' => 'That code is incorrect. Check it and try again.',
        'session-expired' => 'That code has expired. Request a new one.',
        _ => _message(error),
      });
      return false;
    } on FirebaseException catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: switch (error.code) {
          'permission-denied' => 'Phone verified, but saving your profile was denied. Check Firestore security rules.',
          'failed-precondition' => 'Cloud Firestore is not set up yet for this Firebase project.',
          _ => 'Phone verified, but your profile could not be saved. Check your connection and try again.',
        },
      );
      return false;
    } catch (_) {
      state = state.copyWith(isLoading: false, error: 'Verification failed. Please try again.');
      return false;
    }
  }

  Future<void> restoreSession() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      state = const AuthState();
      return;
    }
    try {
      final tokenResult = await firebaseUser.getIdTokenResult();
      final isAdmin = tokenResult.claims?['admin'] == true;
      final partnerDoc = await FirebaseFirestore.instance
          .collection('partners')
          .doc(firebaseUser.uid)
          .get();
      final customerDoc = await FirebaseFirestore.instance
          .collection('customers')
          .doc(firebaseUser.uid)
          .get();
      final partnerStatus = partnerDoc.data()?['status'];
      if (!isAdmin && partnerDoc.exists && customerDoc.exists) {
        await FirebaseAuth.instance.signOut();
        await AppStorage.instance.clearSession();
        state = const AuthState(
          error: 'This number is linked to both a customer and partner profile. Please contact support to resolve the duplicate account.',
        );
        return;
      }
      final isPartner = tokenResult.claims?['partner'] == true ||
          partnerStatus == 'approved';
      final isPendingPartner = partnerStatus == 'pending';
      if (isAdmin || isPartner || isPendingPartner) {
        CustomerProfile? roleProfile;
        try {
          final data = customerDoc.data();
          if (customerDoc.exists && data != null) {
            roleProfile = CustomerProfile.fromJson({
              ...data,
              'id': firebaseUser.uid,
            });
          }
        } catch (_) {
          // Role dashboards can be used without a customer profile.
        }
        await AppStorage.instance.saveSession(
          token: tokenResult.token ?? await firebaseUser.getIdToken() ?? '',
          customerJson: roleProfile == null
              ? ''
              : jsonEncode(roleProfile.toJson()),
        );
        state = AuthState(
          customer: roleProfile,
          isAdmin: isAdmin,
          isPartner: isPartner,
          isPartnerApplicationPending: isPendingPartner,
        );
        return;
      }
    } on FirebaseException {
      // Continue loading a customer session if the claim check fails.
    }
    try {
      final customerDoc = await FirebaseFirestore.instance
          .collection('customers')
          .doc(firebaseUser.uid)
          .get();
      final data = customerDoc.data();
      if (customerDoc.exists && data != null) {
        data['id'] = firebaseUser.uid;
        final customer = CustomerProfile.fromJson(data);
        await AppStorage.instance.saveSession(
          token: await firebaseUser.getIdToken() ?? '',
          customerJson: jsonEncode(customer.toJson()),
        );
        state = state.copyWith(customer: customer);
        return;
      }
    } catch (_) {
      // Continue with the locally cached profile when Firestore is offline.
    }
    final json = await AppStorage.instance.getCustomerJson();
    if (json != null) {
      state = state.copyWith(customer: CustomerProfile.fromJson(
        jsonDecode(json) as Map<String, dynamic>,
      ));
    }
  }

  Future<bool> updateProfile({
    required String name,
    required String email,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final current = state.customer;
    if (user == null || current == null) {
      state = state.copyWith(
        error: 'Please sign in again before editing your profile.',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, error: null);
    try {
      final customerRef = FirebaseFirestore.instance
          .collection('customers')
          .doc(user.uid);
      final existingCustomer = await customerRef.get();
      if (!existingCustomer.exists) {
        state = state.copyWith(
          isLoading: false,
          error: 'Your saved profile could not be found. No changes were made.',
        );
        return false;
      }

      final updated = CustomerProfile(
        id: current.id,
        name: name.trim(),
        email: email.trim(),
        mobile: current.mobile,
      );
      await customerRef.update({
        'name': updated.name,
        'email': updated.email,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await AppStorage.instance.saveSession(
        token: await user.getIdToken() ?? '',
        customerJson: jsonEncode(updated.toJson()),
      );
      state = state.copyWith(isLoading: false, error: null, customer: updated);
      return true;
    } on FirebaseException catch (error) {
      state = state.copyWith(
        isLoading: false,
        error: switch (error.code) {
          'permission-denied' => 'Profile update was denied. Check your Firestore security rules.',
          'unavailable' => 'Firestore is unavailable. Check your connection and try again.',
          _ => 'Could not update your profile. Please try again.',
        },
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not update your profile. Please try again.',
      );
      return false;
    }
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    await AppStorage.instance.clearSession();
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class RegistrationDetails {
  const RegistrationDetails({
    required this.name,
    required this.email,
    required this.mobile,
  });
  final String name;
  final String email;
  final String mobile;
}

class PartnerRegistrationDetails {
  const PartnerRegistrationDetails({
    required this.contactName,
    required this.businessName,
    required this.email,
    required this.mobile,
    required this.trade,
    this.serviceId = '',
    required this.crewCapacity,
    required this.serviceArea,
  });

  final String contactName;
  final String businessName;
  final String email;
  final String mobile;
  final String trade;
  final String serviceId;
  final int crewCapacity;
  final String serviceArea;
}

class CustomerProfile {
  const CustomerProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.mobile,
  });
  final String id;
  final String name;
  final String email;
  final String mobile;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'mobile': mobile,
  };

  factory CustomerProfile.fromJson(Map<String, dynamic> json) =>
      CustomerProfile(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        mobile: json['mobile']?.toString() ?? '',
      );
}

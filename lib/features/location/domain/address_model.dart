class ServiceAddress {
  const ServiceAddress({
    this.id,
    this.isDefault = false,
    required this.label,
    required this.address,
    required this.house,
    required this.street,
    required this.landmark,
    required this.city,
    required this.state,
    required this.pinCode,
    required this.latitude,
    required this.longitude,
  });

  final String? id;
  final bool isDefault;
  final String label;
  final String address;
  final String house;
  final String street;
  final String landmark;
  final String city;
  final String state;
  final String pinCode;
  final double latitude;
  final double longitude;

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'isDefault': isDefault,
    'label': label,
    'address': address,
    'house': house,
    'street': street,
    'landmark': landmark,
    'city': city,
    'state': state,
    'pinCode': pinCode,
    'latitude': latitude,
    'longitude': longitude,
  };

  factory ServiceAddress.fromJson(Map<String, dynamic> json) => ServiceAddress(
    id: json['id']?.toString(),
    isDefault: json['isDefault'] == true,
    label: json['label'] ?? 'Home',
    address: json['address'] ?? '',
    house: json['house'] ?? '',
    street: json['street'] ?? '',
    landmark: json['landmark'] ?? '',
    city: json['city'] ?? '',
    state: json['state'] ?? '',
    pinCode: json['pinCode'] ?? '',
    latitude: (json['latitude'] as num?)?.toDouble() ?? 23.8103,
    longitude: (json['longitude'] as num?)?.toDouble() ?? 90.4125,
  );
}

class ProviderModel {
  final int id;
  final String businessName;
  final double? rating;
  final int? reviewCount;
  final bool isOnline;
  final bool isVerified;
  final double? distanceKm;
  final double? latitude;
  final double? longitude;
  final List<String> serviceTypes;
  final List<String> specialties;
  final String? phone;
  final String? address;

  const ProviderModel({
    required this.id,
    required this.businessName,
    this.rating,
    this.reviewCount,
    this.isOnline = false,
    this.isVerified = false,
    this.distanceKm,
    this.latitude,
    this.longitude,
    this.serviceTypes = const [],
    this.specialties = const [],
    this.phone,
    this.address,
  });

  factory ProviderModel.fromJson(Map<String, dynamic> json) {
    final loc = json['location'] as Map<String, dynamic>?;
    return ProviderModel(
      id: json['provider_id'] ?? json['id'] ?? 0,
      businessName: json['business_name'] ?? json['name'] ?? 'Garage',
      rating: _d(json['rating'] ?? json['rating_avg']),
      reviewCount: json['review_count'] ?? 0,
      isOnline: json['is_online'] == true,
      isVerified: json['is_verified'] == true,
      distanceKm: _d(json['distance_km']),
      latitude: _d(loc?['lat'] ?? json['lat']),
      longitude: _d(loc?['lng'] ?? json['lng']),
      phone: json['public_phone'] ?? json['phone'],
      serviceTypes: (json['services'] as List?)?.cast<String>() ?? [],
      specialties: (json['specialties'] as List?)?.cast<String>() ?? [],
      address: json['address'],
    );
  }

  static double? _d(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }
}

import 'quote_model.dart';

class ServiceRequestModel {
  final int id;
  final int? providerId;
  final String? providerName;
  final String status;
  final String? serviceType;
  final String? vehicleName;
  final String? description;
  final String? address;
  final String? createdAt;
  final QuoteModel? quote;
  final int? embeddedQuoteId;
  final double totalAmount;
  final bool isScheduled;
  final String? scheduledTime;
  final String? technicianName;
  final String? technicianPhone;
  final double? etaMinutes;
  final String? cancelReason;
  final String? rejectReason;
  final String? photoUrl;
  final String? paymentStatus;

  const ServiceRequestModel({
    required this.id,
    this.providerId,
    this.providerName,
    required this.status,
    this.serviceType,
    this.vehicleName,
    this.description,
    this.address,
    this.createdAt,
    this.quote,
    this.embeddedQuoteId,
    this.totalAmount = 0.0,
    this.isScheduled = false,
    this.scheduledTime,
    this.technicianName,
    this.technicianPhone,
    this.etaMinutes,
    this.cancelReason,
    this.rejectReason,
    this.photoUrl,
    this.paymentStatus,
  });

  factory ServiceRequestModel.fromJson(Map<String, dynamic> json) {
    // 1. Map Provider Name
    final provider = json['provider'] as Map<String, dynamic>?;
    final profile = provider?['provider_profile'] as Map<String, dynamic>?;

    final pName = profile?['business_name'] ??
        profile?['businessName'] ??
        provider?['full_name'] ??
        provider?['name'] ??
        json['provider_name'] ??
        'Authorized Garage';

    // 2. Map Service Type
    final sType = json['service_type'];
    final sName = sType is Map<String, dynamic>
        ? (sType['name'] ?? 'General Repair')
        : (sType is String ? sType : 'General Repair');

    // 3. Map Vehicle Name
    final vehicle = json['vehicle'] as Map<String, dynamic>?;
    String vName = 'Your Car';
    if (vehicle != null) {
      final make = vehicle['make']?['name'] ?? '';
      final model = vehicle['model']?['name'] ?? '';
      vName = '$make $model'.trim();
      if (vName.isEmpty) vName = 'Your Car';
    }

    // 4. Parse embedded quote
    final quoteJson = json['quote'] as Map<String, dynamic>?;

    // 5. Parse technician
    final technician = json['technician'] as Map<String, dynamic>?;

    // 5b. Parse payment status
    final paymentJson = json['payment'] as Map<String, dynamic>?;
    final paymentStatus = paymentJson?['status'] as String?
        ?? json['payment_status'] as String?;

    // 5c. Parse embedded quote_id (may come separately even if quote not embedded)
    final embeddedQuoteId = quoteJson != null
        ? (quoteJson['id'] as int?)
        : (json['quote_id'] as int?);

    return ServiceRequestModel(
      id: json['request_id'] ?? json['id'] ?? 0,
      providerId: provider?['id'],
      providerName: pName,
      status: json['status'] ?? 'PENDING',
      serviceType: sName,
      vehicleName: vName,
      description: json['description'],
      address: json['incident_address'] ?? json['address'],
      createdAt: json['created_at'],
      quote: quoteJson != null ? QuoteModel.fromJson(quoteJson) : null,
      embeddedQuoteId: embeddedQuoteId,
      totalAmount: double.tryParse(
        (json['total_amount'] ?? json['final_price'] ?? 0).toString(),
      ) ?? 0.0,
      isScheduled: json['is_scheduled'] == true,
      scheduledTime: json['scheduled_time'],
      technicianName: technician?['full_name'] ?? json['technician_name'],
      technicianPhone: technician?['phone'] ?? json['technician_phone'],
      etaMinutes: _d(json['eta_minutes']),
      cancelReason: json['cancel_reason'],
      rejectReason: json['reject_reason'],
      photoUrl: json['photo_url'] ?? json['photo'],
      paymentStatus: paymentStatus,
    );
  }

  static double? _d(dynamic v) {
    if (v == null) return null;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  bool get isActive => const {
    'PENDING',
    'ACCEPTED',
    'EN_ROUTE',
    'ARRIVED',
    'DIAGNOSING',
    'QUOTE_PENDING',
    'QUOTE_ACCEPTED',
    'IN_PROGRESS',
  }.contains(status.toUpperCase());

  bool get needsQuoteApproval =>
      status.toUpperCase() == 'QUOTE_PENDING' && quote != null;

  bool get isTerminal => const {
    'COMPLETED', 'CANCELLED', 'REJECTED',
  }.contains(status.toUpperCase());

  int? get quoteId => quote?.id ?? embeddedQuoteId;

  /// Create a copy with a fetched quote merged in.
  ServiceRequestModel copyWithQuote(QuoteModel q) => ServiceRequestModel(
    id: id,
    providerId: providerId,
    providerName: providerName,
    status: status,
    serviceType: serviceType,
    vehicleName: vehicleName,
    description: description,
    address: address,
    createdAt: createdAt,
    quote: q,
    embeddedQuoteId: q.id,
    totalAmount: totalAmount > 0 ? totalAmount : q.totalAmount,
    isScheduled: isScheduled,
    scheduledTime: scheduledTime,
    technicianName: technicianName,
    technicianPhone: technicianPhone,
    etaMinutes: etaMinutes,
    cancelReason: cancelReason,
    rejectReason: rejectReason,
    photoUrl: photoUrl,
    paymentStatus: paymentStatus,
  );
}

import 'package:dio/dio.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/localization/app_localizations.dart';
import '../models/provider_model.dart';
import '../models/vehicle_model.dart';
import '../models/service_request_model.dart';
import '../models/quote_model.dart';
import '../../../auth/data/models/user_model.dart';

class HomeRemoteSource {
  final Dio dio;
  HomeRemoteSource(this.dio);

  /// Quote endpoints live under /api/v1/provider/quotes/ not /api/v1/driver/
  String get _providerBase {
    final base = dio.options.baseUrl; // https://roadhero.online/api/v1/driver/
    return base.replaceAll('/driver/', '/provider/');
  }

  // ─── Profile ────────────────────────────────────
  Future<UserModel> getProfile() async {
    try {
      final r = await dio.get('users/me');
      final data = r.data['data'] ?? r.data;
      return UserModel.fromJson(data);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<UserModel> updateProfile(Map<String, dynamic> body) async {
    try {
      final r = await dio.put('users/me', data: body);
      final data = r.data['data'] ?? r.data;
      return UserModel.fromJson(data);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<void> updateSettings(Map<String, dynamic> body) async {
    try {
      await dio.patch('users/me/settings', data: body);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  // ─── Providers ──────────────────────────────────
  Future<List<ProviderModel>> getNearbyProviders({
    required double lat,
    required double lng,
    String? search,
    double? radiusKm,
    bool? isOnline,
    int? serviceTypeId,
    double? minRating,
    bool? isVerified,
    String? sortBy,
    int? limit,
  }) async {
    try {
      final params = <String, dynamic>{'lat': lat, 'lng': lng};
      if (search != null && search.isNotEmpty) params['search'] = search;
      if (radiusKm != null) params['radius_km'] = radiusKm;
      if (isOnline != null) params['is_online'] = isOnline;
      if (serviceTypeId != null) params['service_type_id'] = serviceTypeId;
      if (minRating != null) params['min_rating'] = minRating;
      if (isVerified != null) params['is_verified'] = isVerified;
      if (sortBy != null) params['sort_by'] = sortBy;
      if (limit != null) params['limit'] = limit;

      final r = await dio.get('providers/nearby', queryParameters: params);
      final dynamic data = r.data['data'];
      List results = [];
      if (data is Map) {
        results = data['results'] ?? [];
      } else if (data is List) {
        results = data;
      }
      return results.map((e) => ProviderModel.fromJson(e)).toList();
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<ProviderModel> getProviderDetail(int id) async {
    try {
      final r = await dio.get('providers/$id');
      return ProviderModel.fromJson(r.data['data'] ?? r.data);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<List<Map<String, dynamic>>> getProviderSpareParts(
    int providerId,
  ) async {
    try {
      final r = await dio.get('providers/$providerId/spare-parts');
      final dynamic data = r.data;
      List<dynamic> items = [];
      if (data['data'] != null) {
        items = data['data'] is List
            ? data['data']
            : (data['data']['results'] ?? []);
      }
      return items.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  // ─── Quote Engine (mounted under /api/v1/provider/quotes/) ────
  Future<QuoteModel> getQuoteDetail(int quoteId) async {
    try {
      final r = await dio.get('${_providerBase}quotes/$quoteId');
      return QuoteModel.fromJson(r.data['data']);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<void> approveQuote(int quoteId) async {
    try {
      await dio.post('${_providerBase}quotes/$quoteId/approve');
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<void> rejectQuote(int quoteId, {
    required String reason,
    double? counterOffer,
  }) async {
    try {
      await dio.post(
        '${_providerBase}quotes/$quoteId/reject',
        data: {
          'reason': reason,
          if (counterOffer != null) 'counter_amount': counterOffer,
        },
      );
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  // ─── Service Requests ──────────────────────────
  Future<ServiceRequestModel> createRequest({
    required int serviceTypeId,
    required int vehicleId,
    required String description,
    required double lat,
    required double lng,
    String? address,
    int? providerId,
    bool isScheduled = false,
    String? scheduledTime,
    String? photoUrl,
  }) async {
    try {
      final body = <String, dynamic>{
        'service_type_id': serviceTypeId,
        'vehicle_id': vehicleId,
        'description': description,
        'location': {
          'lat': lat,
          'lng': lng,
          if (address != null) 'address': address,
        },
        'is_scheduled': isScheduled,
        if (providerId != null) 'provider_id': providerId,
        if (scheduledTime != null) 'scheduled_time': scheduledTime,
        if (photoUrl != null) 'photo_url': photoUrl,
      };

      final r = await dio.post('requests/', data: body);
      return ServiceRequestModel.fromJson(r.data['data']);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<List<ServiceRequestModel>> getRequests({String? statusGroup}) async {
    try {
      final params = <String, dynamic>{};
      if (statusGroup != null) params['status_group'] = statusGroup;
      final r = await dio.get('requests/', queryParameters: params);
      final list = r.data['data'] ?? r.data;
      if (list is List) {
        return list.map((e) => ServiceRequestModel.fromJson(e)).toList();
      }
      return [];
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<void> cancelRequest(int id) async {
    try {
      await dio.patch('requests/$id/cancel');
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<ServiceRequestModel> getRequestDetail(int id) async {
    try {
      final r = await dio.get('requests/$id');
      final Map<String, dynamic> payload = r.data['data'] != null
          ? (r.data['data'] as Map<String, dynamic>)
          : (r.data as Map<String, dynamic>);
      return ServiceRequestModel.fromJson(payload);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  // ─── Reschedule & Rebook ────────────────────────
  Future<void> rescheduleRequest(int requestId, String newScheduledTime) async {
    try {
      await dio.patch('requests/$requestId/reschedule', data: {
        'scheduled_time': newScheduledTime,
      });
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<ServiceRequestModel> rebookRequest(int requestId) async {
    try {
      final r = await dio.post('requests/$requestId/rebook');
      return ServiceRequestModel.fromJson(r.data['data']);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  // ─── Payments ────────────────────────────────────
  Future<Map<String, dynamic>> initiateChapaPayment(
    int requestId, {
    double? amount,
  }) async {
    try {
      // Chapa requires a valid https:// return_url — deep link scheme is rejected.
      // We use the roadhero web domain; the deep link is handled via app-resume detection.
      const returnUrl = 'https://roadhero.online/payment/complete';

      final r = await dio.post(
        'requests/$requestId/pay/chapa',
        data: {
          if (amount != null && amount > 0) 'amount': amount.toStringAsFixed(0),
          'return_url': returnUrl,
        },
      );
      return {
        'checkout_url': r.data['data']['checkout_url'],
        'tx_ref': r.data['data']['tx_ref'],
        'payment_id': r.data['data']['payment_id'],
      };
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<void> confirmManualPayment(int requestId, {double? amount}) async {
    try {
      await dio.post(
        'requests/$requestId/pay/manual',
        data: {if (amount != null) 'amount': amount},
      );
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  /// Fetch quote detail for a request by scanning the request's active quote id.
  /// The backend exposes quote id via GET /requests/{id} when status==QUOTE_PENDING.
  Future<QuoteModel?> fetchQuoteForRequest(int requestId) async {
    try {
      final r = await dio.get('requests/$requestId');
      final payload = r.data['data'] ?? r.data;
      final quoteJson = payload['quote'] as Map<String, dynamic>?;
      if (quoteJson != null) return QuoteModel.fromJson(quoteJson);
      // If not embedded, try fetching via quote_id field
      final quoteId = payload['quote_id'] as int?;
      if (quoteId != null) return getQuoteDetail(quoteId);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Actively trigger Chapa verification on the backend.
  /// Call this when user returns from Chapa browser — backend verifies with Chapa API
  /// and marks COMPLETED if successful. Returns the resulting payment_status string.
  Future<String?> verifyChapaPayment(int requestId) async {
    try {
      final r = await dio.post('requests/$requestId/pay/verify');
      final payload = r.data['data'] ?? r.data;
      return payload['payment_status'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// Check payment status by re-fetching request detail.
  /// Returns the payment status string or null if not available.
  Future<String?> checkPaymentStatus(int requestId) async {
    try {
      final r = await dio.get('requests/$requestId');
      final payload = r.data['data'] ?? r.data;
      final payment = payload['payment'] as Map<String, dynamic>?;
      if (payment != null) return payment['status'] as String?;
      return payload['payment_status'] as String?;
    } catch (_) {
      return null;
    }
  }

  // ─── Favorites ──────────────────────────────────
  Future<List<ProviderModel>> getFavorites() async {
    try {
      final r = await dio.get('favorites/');
      final list = r.data['data'] ?? r.data;
      if (list is List) {
        return list.map((e) => ProviderModel.fromJson(e)).toList();
      }
      return [];
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<void> addFavorite(int providerId) async {
    try {
      await dio.post('favorites/', data: {'provider_id': providerId});
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<void> removeFavorite(int providerId) async {
    try {
      await dio.delete('favorites/$providerId');
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  // ─── Notifications ─────────────────────────────
  Future<List<Map<String, dynamic>>> getNotifications() async {
    try {
      final r = await dio.get('notifications/');
      var list = r.data['data'] ?? r.data;
      if (list is Map<String, dynamic> && list.containsKey('results')) {
        list = list['results'];
      }
      if (list is List) return list.cast<Map<String, dynamic>>();
      return [];
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<void> markNotificationRead(int id) async {
    try {
      await dio.patch('notifications/$id/read');
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<void> markAllNotificationsRead() async {
    try {
      await dio.patch('notifications/read-all');
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  // ─── Vehicles ───────────────────────────────────
  Future<List<VehicleModel>> getVehicles() async {
    try {
      final r = await dio.get('vehicles/');
      final list = r.data['data'] ?? r.data;
      if (list is List) {
        return list.map((e) => VehicleModel.fromJson(e)).toList();
      }
      return [];
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<VehicleModel> addVehicle(Map<String, dynamic> body) async {
    try {
      final r = await dio.post('vehicles/', data: body);
      return VehicleModel.fromJson(r.data['data'] ?? r.data);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<void> deleteVehicle(int id) async {
    try {
      await dio.delete('vehicles/$id');
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  // ─── Meta ───────────────────────────────────────
  Future<List<Map<String, dynamic>>> getVehicleMakes() async {
    try {
      final r = await dio.get('meta/vehicle-makes');
      final data = r.data['data'] ?? r.data;
      return data is List ? data.cast<Map<String, dynamic>>() : [];
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<List<Map<String, dynamic>>> getVehicleModels(int makeId) async {
    try {
      final r = await dio.get('meta/vehicle-makes/$makeId/models');
      final data = r.data['data'] ?? r.data;
      return data is List ? data.cast<Map<String, dynamic>>() : [];
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<List<Map<String, dynamic>>> getServiceTypes() async {
    try {
      final r = await dio.get('meta/service-types');
      final data = r.data['data'] ?? r.data;
      return data is List ? data.cast<Map<String, dynamic>>() : [];
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  // ─── AI ─────────────────────────────────────────
  Future<Map<String, dynamic>> diagnose({
    required String symptoms,
    int? vehicleId,
  }) async {
    try {
      final lang = LanguageNotifier().value;
      final r = await dio.post(
        'ai/diagnose',
        data: {
          'symptoms': symptoms,
          if (vehicleId != null) 'vehicle_id': vehicleId,
          'language': lang.toUpperCase(),
        },
      );
      return Map<String, dynamic>.from(r.data['data'] ?? r.data);
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  // ─── Reviews ────────────────────────────────────
  Future<Map<String, dynamic>> submitReview(int requestId, {
    required int rating,
    String comment = '',
    List<String> tags = const [],
  }) async {
    try {
      final r = await dio.post(
        'requests/$requestId/reviews',
        data: {'rating': rating, 'comment': comment, 'tags': tags},
      );
      return r.data['data'] ?? r.data;
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  Future<Map<String, dynamic>> getReview(int requestId) async {
    try {
      final r = await dio.get('requests/$requestId/reviews');
      return r.data['data'] ?? r.data;
    } catch (_) {
      return {'already_submitted': false};
    }
  }

  Future<List<Map<String, dynamic>>> getProviderReviews(int providerId) async {
    try {
      final r = await dio.get('providers/$providerId/reviews');
      final dynamic data = r.data;
      List<dynamic> items = [];
      if (data['data'] != null) {
        items = data['data'] is List
            ? data['data']
            : (data['data']['results'] ?? []);
      }
      return items.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  // ─── File Upload ────────────────────────────────
  Future<String?> uploadPhoto(String filePath) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath),
      });
      final r = await dio.post('utils/upload', data: formData);
      return r.data['data']?['url'];
    } on DioException catch (e) {
      throw _err(e);
    }
  }

  ServerException _err(DioException e) {
    String msg = 'Request failed. Please try again.';
    String? errorCode;
    if (e.response?.data is Map) {
      msg = e.response?.data['message'] ?? msg;
      errorCode = e.response?.data['error_code'];
    }
    return ServerException(msg, statusCode: e.response?.statusCode, errorCode: errorCode);
  }
}

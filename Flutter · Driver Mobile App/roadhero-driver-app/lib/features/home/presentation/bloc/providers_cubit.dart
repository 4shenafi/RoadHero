import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/provider_model.dart';

// ─── State ────────────────────────────────────────────
enum ProvidersStatus { initial, loading, loaded, error }

class ProvidersState extends Equatable {
  final ProvidersStatus status;
  final List<ProviderModel> providers;
  final List<ProviderModel> filtered;
  final String query;
  final int? selectedServiceTypeId;
  final String? error;
  final String sortBy; // distance, rating, name
  final bool? onlineOnly;

  const ProvidersState({
    this.status = ProvidersStatus.initial,
    this.providers = const [],
    this.filtered = const [],
    this.query = '',
    this.selectedServiceTypeId,
    this.error,
    this.sortBy = 'distance',
    this.onlineOnly,
  });

  ProvidersState copyWith({
    ProvidersStatus? status,
    List<ProviderModel>? providers,
    List<ProviderModel>? filtered,
    String? query,
    int? selectedServiceTypeId,
    String? error,
    String? sortBy,
    bool? onlineOnly,
    bool clearServiceFilter = false,
    bool clearOnlineFilter = false,
  }) =>
      ProvidersState(
        status: status ?? this.status,
        providers: providers ?? this.providers,
        filtered: filtered ?? this.filtered,
        query: query ?? this.query,
        selectedServiceTypeId: clearServiceFilter
            ? null
            : (selectedServiceTypeId ?? this.selectedServiceTypeId),
        error: error,
        sortBy: sortBy ?? this.sortBy,
        onlineOnly: clearOnlineFilter
            ? null
            : (onlineOnly ?? this.onlineOnly),
      );

  @override
  List<Object?> get props =>
      [status, providers, filtered, query, selectedServiceTypeId, error, sortBy, onlineOnly];
}

// ─── Cubit ────────────────────────────────────────────
class ProvidersCubit extends Cubit<ProvidersState> {
  final HomeRemoteSource _remote;
  Timer? _debounce;
  double _lat = 0;
  double _lng = 0;

  ProvidersCubit(this._remote) : super(const ProvidersState());

  /// Load providers by location. Called when ExploreScreen opens.
  Future<void> loadProviders({
    required double lat,
    required double lng,
    double? radiusKm,
  }) async {
    _lat = lat;
    _lng = lng;
    emit(state.copyWith(status: ProvidersStatus.loading, error: null));
    await _fetchFromServer();
  }

  /// Search with debounce (400ms). Server-side search.
  void search(String query) {
    emit(state.copyWith(query: query));
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetchFromServer();
    });
  }

  /// Filter by service type (server-side)
  void filterByServiceType(int? serviceTypeId) {
    if (serviceTypeId == null || serviceTypeId == state.selectedServiceTypeId) {
      // Toggle off
      emit(state.copyWith(clearServiceFilter: true));
    } else {
      emit(state.copyWith(selectedServiceTypeId: serviceTypeId));
    }
    _fetchFromServer();
  }

  /// Sort by distance, rating, or name (server-side)
  void setSortBy(String sortBy) {
    emit(state.copyWith(sortBy: sortBy));
    _fetchFromServer();
  }

  /// Toggle online-only filter
  void toggleOnlineOnly() {
    if (state.onlineOnly == true) {
      emit(state.copyWith(clearOnlineFilter: true));
    } else {
      emit(state.copyWith(onlineOnly: true));
    }
    _fetchFromServer();
  }

  /// Clear all filters and re-fetch
  void clearFilters() {
    emit(state.copyWith(
      query: '',
      clearServiceFilter: true,
      clearOnlineFilter: true,
      sortBy: 'distance',
    ));
    _fetchFromServer();
  }

  /// Core fetch method — sends all active filters to the server.
  Future<void> _fetchFromServer() async {
    if (_lat == 0 && _lng == 0) return;

    emit(state.copyWith(status: ProvidersStatus.loading, error: null));
    try {
      final providers = await _remote.getNearbyProviders(
        lat: _lat,
        lng: _lng,
        search: state.query.isNotEmpty ? state.query : null,
        serviceTypeId: state.selectedServiceTypeId,
        isOnline: state.onlineOnly,
        sortBy: state.sortBy,
      );
      if (isClosed) return;
      emit(state.copyWith(
        status: ProvidersStatus.loaded,
        providers: providers,
        filtered: providers,
      ));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(
        status: ProvidersStatus.error,
        error: e.toString(),
      ));
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}

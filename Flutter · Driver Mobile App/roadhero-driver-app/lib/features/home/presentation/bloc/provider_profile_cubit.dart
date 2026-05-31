import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/provider_model.dart';

// ─── State ────────────────────────────────────────────
enum ProviderProfileStatus { initial, loading, loaded, error }

class ProviderProfileState extends Equatable {
  final ProviderProfileStatus status;
  final ProviderModel? provider;
  final List<Map<String, dynamic>> spareParts;
  final List<Map<String, dynamic>> reviews;
  final bool loadingParts;
  final bool loadingReviews;
  final String? error;

  const ProviderProfileState({
    this.status = ProviderProfileStatus.initial,
    this.provider,
    this.spareParts = const [],
    this.reviews = const [],
    this.loadingParts = false,
    this.loadingReviews = false,
    this.error,
  });

  ProviderProfileState copyWith({
    ProviderProfileStatus? status,
    ProviderModel? provider,
    List<Map<String, dynamic>>? spareParts,
    List<Map<String, dynamic>>? reviews,
    bool? loadingParts,
    bool? loadingReviews,
    String? error,
  }) =>
      ProviderProfileState(
        status: status ?? this.status,
        provider: provider ?? this.provider,
        spareParts: spareParts ?? this.spareParts,
        reviews: reviews ?? this.reviews,
        loadingParts: loadingParts ?? this.loadingParts,
        loadingReviews: loadingReviews ?? this.loadingReviews,
        error: error,
      );

  @override
  List<Object?> get props =>
      [status, provider, spareParts, reviews, loadingParts, loadingReviews, error];
}

// ─── Cubit ────────────────────────────────────────────
class ProviderProfileCubit extends Cubit<ProviderProfileState> {
  final HomeRemoteSource _remote;

  ProviderProfileCubit(this._remote) : super(const ProviderProfileState());

  /// Load full provider detail by ID.
  Future<void> loadProfile(int providerId, {ProviderModel? preview}) async {
    // Show preview data immediately while full detail loads
    if (preview != null) {
      emit(state.copyWith(
        status: ProviderProfileStatus.loading,
        provider: preview,
      ));
    } else {
      emit(state.copyWith(status: ProviderProfileStatus.loading));
    }

    try {
      final detail = await _remote.getProviderDetail(providerId);
      emit(state.copyWith(
        status: ProviderProfileStatus.loaded,
        provider: detail,
      ));
    } catch (e) {
      // Keep preview data if available, just mark as loaded
      if (state.provider != null) {
        emit(state.copyWith(status: ProviderProfileStatus.loaded));
      } else {
        emit(state.copyWith(
          status: ProviderProfileStatus.error,
          error: 'Failed to load garage details.',
        ));
      }
    }
  }

  /// Lazy-load spare parts (called when tab is selected)
  Future<void> loadSpareParts(int providerId) async {
    if (state.spareParts.isNotEmpty) return; // Already loaded
    emit(state.copyWith(loadingParts: true));
    try {
      final parts = await _remote.getProviderSpareParts(providerId);
      emit(state.copyWith(spareParts: parts, loadingParts: false));
    } catch (_) {
      emit(state.copyWith(loadingParts: false));
    }
  }

  /// Lazy-load reviews (called when tab is selected)
  Future<void> loadReviews(int providerId) async {
    if (state.reviews.isNotEmpty) return; // Already loaded
    emit(state.copyWith(loadingReviews: true));
    try {
      final reviews = await _remote.getProviderReviews(providerId);
      emit(state.copyWith(reviews: reviews, loadingReviews: false));
    } catch (_) {
      emit(state.copyWith(loadingReviews: false));
    }
  }
}

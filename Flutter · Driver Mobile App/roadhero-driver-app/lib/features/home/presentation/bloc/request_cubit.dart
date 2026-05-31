import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/service_request_model.dart';

// ─── State ────────────────────────────────────────────
enum RequestStatus { initial, loading, loaded, error }

class RequestState extends Equatable {
  final RequestStatus status;
  final List<ServiceRequestModel> active;
  final List<ServiceRequestModel> history;
  final String? error;

  const RequestState({
    this.status = RequestStatus.initial,
    this.active = const [],
    this.history = const [],
    this.error,
  });

  RequestState copyWith({
    RequestStatus? status,
    List<ServiceRequestModel>? active,
    List<ServiceRequestModel>? history,
    String? error,
  }) =>
      RequestState(
        status: status ?? this.status,
        active: active ?? this.active,
        history: history ?? this.history,
        error: error,
      );

  @override
  List<Object?> get props => [status, active, history, error];
}

// ─── Cubit ────────────────────────────────────────────
class RequestCubit extends Cubit<RequestState> {
  final HomeRemoteSource _remote;
  Timer? _pollTimer;

  static const _pollInterval = Duration(seconds: 15);

  RequestCubit(this._remote) : super(const RequestState());

  /// Start auto-polling for active requests so the home banner stays live.
  void startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_pollInterval, (_) => _silentRefreshActive());
  }

  Future<void> _silentRefreshActive() async {
    if (isClosed) return;
    try {
      final active = await _remote.getRequests(statusGroup: 'active');
      if (!isClosed) emit(state.copyWith(active: active));
    } catch (_) {}
  }

  @override
  Future<void> close() {
    _pollTimer?.cancel();
    return super.close();
  }

  /// Load both active and history requests in parallel.
  Future<void> loadRequests() async {
    emit(state.copyWith(status: RequestStatus.loading, error: null));
    try {
      final results = await Future.wait([
        _remote.getRequests(statusGroup: 'active'),
        _remote.getRequests(statusGroup: 'history'),
      ]);
      emit(state.copyWith(
        status: RequestStatus.loaded,
        active: results[0],
        history: results[1],
      ));
    } catch (e) {
      emit(state.copyWith(
        status: RequestStatus.error,
        error: 'Failed to load activity.',
      ));
    }
  }

  /// Refresh (pull-to-refresh). Same as load but silent.
  Future<void> refresh() async {
    try {
      final results = await Future.wait([
        _remote.getRequests(statusGroup: 'active'),
        _remote.getRequests(statusGroup: 'history'),
      ]);
      emit(state.copyWith(
        status: RequestStatus.loaded,
        active: results[0],
        history: results[1],
      ));
    } catch (_) {}
  }

  /// Get a single request detail
  Future<ServiceRequestModel?> getDetail(int id) async {
    try {
      return await _remote.getRequestDetail(id);
    } catch (_) {
      return null;
    }
  }
}

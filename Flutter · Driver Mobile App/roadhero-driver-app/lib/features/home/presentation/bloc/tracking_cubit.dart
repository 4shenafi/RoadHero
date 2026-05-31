import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/service_request_model.dart';

// ─── State ────────────────────────────────────────────
enum TrackingStatus { initial, loading, tracking, completed, cancelled, error }

class TrackingState extends Equatable {
  final TrackingStatus status;
  final ServiceRequestModel? request;
  final String? error;
  final bool quoteActionLoading;

  const TrackingState({
    this.status = TrackingStatus.initial,
    this.request,
    this.error,
    this.quoteActionLoading = false,
  });

  TrackingState copyWith({
    TrackingStatus? status,
    ServiceRequestModel? request,
    String? error,
    bool? quoteActionLoading,
  }) =>
      TrackingState(
        status: status ?? this.status,
        request: request ?? this.request,
        error: error,
        quoteActionLoading: quoteActionLoading ?? this.quoteActionLoading,
      );

  @override
  List<Object?> get props => [status, request, error, quoteActionLoading];
}

// ─── Cubit ────────────────────────────────────────────
/// Manages real-time tracking of a single service request.
class TrackingCubit extends Cubit<TrackingState> {
  final HomeRemoteSource _remote;
  final int requestId;
  Timer? _pollTimer;
  int? _knownQuoteId;

  static const _pollInterval = Duration(seconds: 10);

  /// Statuses where polling should stop.
  /// COMPLETED is intentionally excluded so paymentStatus updates are reflected live.
  static const _stopPollingStatuses = {
    'CANCELLED', 'REJECTED',
  };

  TrackingCubit({
    required this.requestId,
    required HomeRemoteSource remote,
    int? quoteId,
  })  : _remote = remote,
        _knownQuoteId = quoteId,
        super(const TrackingState());

  /// Set quote ID (e.g., from notification payload)
  void setQuoteId(int quoteId) {
    _knownQuoteId = quoteId;
    // If we're currently in QUOTE_PENDING, fetch it immediately
    if (state.request?.status.toUpperCase() == 'QUOTE_PENDING') {
      _fetchQuote(quoteId);
    }
  }

  /// Start polling for request status updates.
  void startTracking() {
    _poll(); // Immediate first call
    _pollTimer = Timer.periodic(_pollInterval, (_) => _poll());
  }

  Future<void> _poll() async {
    if (state.status == TrackingStatus.initial) {
      emit(state.copyWith(status: TrackingStatus.loading));
    }
    try {
      final request = await _remote.getRequestDetail(requestId);
      if (isClosed) return;

      final upperStatus = request.status.toUpperCase();

      TrackingStatus trackingStatus;
      if (upperStatus == 'COMPLETED') {
        trackingStatus = TrackingStatus.completed;
      } else if (upperStatus == 'CANCELLED' || upperStatus == 'REJECTED') {
        trackingStatus = TrackingStatus.cancelled;
      } else {
        trackingStatus = TrackingStatus.tracking;
      }

      emit(state.copyWith(
        status: trackingStatus,
        request: request,
      ));

      // If QUOTE_PENDING, try to fetch the quote separately
      if (upperStatus == 'QUOTE_PENDING' && request.quote == null) {
        // Use embeddedQuoteId from response if available
        if (request.embeddedQuoteId != null) {
          _knownQuoteId = request.embeddedQuoteId;
        }
        _tryFetchQuote();
      }

      // Stop polling on terminal or static statuses
      if (_stopPollingStatuses.contains(upperStatus)) {
        _pollTimer?.cancel();
      }
    } catch (e) {
      if (isClosed) return;
      // Only show error if we don't already have data
      if (state.request == null) {
        emit(state.copyWith(
          status: TrackingStatus.error,
          error: 'Failed to load tracking data: ${e.toString()}',
        ));
      }
    }
  }

  /// Force refresh (user-initiated). Restarts polling if it was stopped.
  Future<void> refresh() async {
    await _poll();
    // Restart polling if status is now pollable again
    final upperStatus = state.request?.status.toUpperCase() ?? '';
    if (!_stopPollingStatuses.contains(upperStatus)) {
      _pollTimer?.cancel();
      _pollTimer = Timer.periodic(_pollInterval, (_) => _poll());
    }
  }

  /// Cancel the pending service request
  Future<void> cancelRequest() async {
    emit(state.copyWith(status: TrackingStatus.loading));
    try {
      await _remote.cancelRequest(requestId);
      emit(state.copyWith(status: TrackingStatus.cancelled));
      _pollTimer?.cancel();
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(
        status: TrackingStatus.tracking,
        error: 'Failed to cancel request.',
      ));
    }
  }

  /// Try to fetch the quote when in QUOTE_PENDING status
  Future<void> _tryFetchQuote() async {
    if (_knownQuoteId != null) {
      await _fetchQuote(_knownQuoteId!);
      return;
    }
    // No known quoteId: try fetching via the request detail (may embed quote or quote_id)
    try {
      final quote = await _remote.fetchQuoteForRequest(requestId);
      if (isClosed || quote == null) return;
      _knownQuoteId = quote.id;
      final req = state.request;
      if (req != null) {
        emit(state.copyWith(request: req.copyWithQuote(quote)));
      }
    } catch (_) {}
  }

  Future<void> _fetchQuote(int quoteId) async {
    try {
      final quote = await _remote.getQuoteDetail(quoteId);
      if (isClosed) return;
      final req = state.request;
      if (req != null) {
        emit(state.copyWith(
          request: req.copyWithQuote(quote),
        ));
      }
    } catch (_) {
      // Silently fail — the UI will handle the missing quote gracefully
    }
  }

  /// Approve the pending quote
  Future<void> approveQuote() async {
    final quoteId = state.request?.quote?.id ?? _knownQuoteId;
    if (quoteId == null) return;

    emit(state.copyWith(quoteActionLoading: true));
    try {
      await _remote.approveQuote(quoteId);
      // Restart polling so status transitions are picked up
      _pollTimer?.cancel();
      await _poll();
      emit(state.copyWith(quoteActionLoading: false));
      _pollTimer = Timer.periodic(_pollInterval, (_) => _poll());
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(
        quoteActionLoading: false,
        error: 'Failed to approve quote.',
      ));
    }
  }

  /// Reject the pending quote
  Future<void> rejectQuote({
    required String reason,
    double? counterOffer,
  }) async {
    final quoteId = state.request?.quote?.id ?? _knownQuoteId;
    if (quoteId == null) return;

    emit(state.copyWith(quoteActionLoading: true));
    try {
      await _remote.rejectQuote(quoteId, reason: reason, counterOffer: counterOffer);
      // Restart polling so status transitions are picked up
      _pollTimer?.cancel();
      await _poll();
      emit(state.copyWith(quoteActionLoading: false));
      _pollTimer = Timer.periodic(_pollInterval, (_) => _poll());
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(
        quoteActionLoading: false,
        error: 'Failed to reject quote.',
      ));
    }
  }

  @override
  Future<void> close() {
    _pollTimer?.cancel();
    return super.close();
  }
}

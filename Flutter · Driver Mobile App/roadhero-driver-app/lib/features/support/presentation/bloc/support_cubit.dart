import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/support_remote_source.dart';
import '../../data/models/support_models.dart';

// ─── State ───────────────────────────────────────

enum SupportStatus { initial, loading, loaded, error }

class SupportState extends Equatable {
  final SupportStatus status;
  final List<SupportThread> threads;
  final List<SupportMessage> messages;
  final String? error;
  final bool sendingMessage;

  const SupportState({
    this.status = SupportStatus.initial,
    this.threads = const [],
    this.messages = const [],
    this.error,
    this.sendingMessage = false,
  });

  SupportState copyWith({
    SupportStatus? status,
    List<SupportThread>? threads,
    List<SupportMessage>? messages,
    String? error,
    bool? sendingMessage,
  }) {
    return SupportState(
      status: status ?? this.status,
      threads: threads ?? this.threads,
      messages: messages ?? this.messages,
      error: error,
      sendingMessage: sendingMessage ?? this.sendingMessage,
    );
  }

  @override
  List<Object?> get props => [status, threads, messages, error, sendingMessage];
}

// ─── Cubit ───────────────────────────────────────

class SupportCubit extends Cubit<SupportState> {
  final SupportRemoteSource _remote;

  SupportCubit(this._remote) : super(const SupportState());

  Future<void> loadThreads() async {
    emit(state.copyWith(status: SupportStatus.loading));
    try {
      final threads = await _remote.getThreads();
      emit(state.copyWith(status: SupportStatus.loaded, threads: threads));
    } catch (e) {
      emit(state.copyWith(status: SupportStatus.error, error: e.toString()));
    }
  }

  Future<bool> createThread({
    required String subject,
    required String threadType,
    int? relatedRequestId,
    required String message,
  }) async {
    try {
      await _remote.createThread(
        subject: subject,
        threadType: threadType,
        relatedRequestId: relatedRequestId,
        initialMessage: message,
      );
      await loadThreads();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> loadMessages(int threadId) async {
    emit(state.copyWith(status: SupportStatus.loading, messages: []));
    try {
      final messages = await _remote.getMessages(threadId);
      emit(state.copyWith(status: SupportStatus.loaded, messages: messages));
    } catch (e) {
      emit(state.copyWith(status: SupportStatus.error, error: e.toString()));
    }
  }

  Future<void> sendMessage(int threadId, String content) async {
    emit(state.copyWith(sendingMessage: true));
    try {
      final msg = await _remote.sendMessage(threadId, content);
      emit(state.copyWith(
        sendingMessage: false,
        messages: [...state.messages, msg],
      ));
    } catch (_) {
      emit(state.copyWith(sendingMessage: false));
    }
  }
}

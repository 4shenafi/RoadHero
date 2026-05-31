import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/api/auth_interceptor.dart';

// ─── Events ───────────────────────────────────────────
sealed class AuthEvent {}

class CheckSession extends AuthEvent {}

class RegisterSubmitted extends AuthEvent {
  final String phone;
  final String name;
  final String password;
  final Map<String, dynamic>? vehicle;
  RegisterSubmitted({required this.phone, required this.name, required this.password, this.vehicle});
}

class VerifyOtpSubmitted extends AuthEvent {
  final String phone;
  final String otp;
  VerifyOtpSubmitted({required this.phone, required this.otp});
}

class LoginSubmitted extends AuthEvent {
  final String phone;
  final String password;
  LoginSubmitted({required this.phone, required this.password});
}

class LogoutRequested extends AuthEvent {
  final bool forceLocalOnly;
  LogoutRequested({this.forceLocalOnly = false});
}

class ForgotPasswordSubmitted extends AuthEvent {
  final String phone;
  ForgotPasswordSubmitted({required this.phone});
}

class ResetPasswordSubmitted extends AuthEvent {
  final String phone;
  final String otp;
  final String newPassword;
  ResetPasswordSubmitted({required this.phone, required this.otp, required this.newPassword});
}

// ─── States ───────────────────────────────────────────
sealed class AuthState {}

class AuthInitial extends AuthState {}
class AuthLoading extends AuthState {}
class Authenticated extends AuthState {}
class Unauthenticated extends AuthState {}

class RegistrationSuccess extends AuthState {
  final String phone;
  final String? otp;
  RegistrationSuccess(this.phone, {this.otp});
}

class OtpVerified extends AuthState {}

class ForgotPasswordSent extends AuthState {
  final String phone;
  final String? otp;
  ForgotPasswordSent(this.phone, {this.otp});
}

class PasswordResetSuccess extends AuthState {}

class AuthError extends AuthState {
  final String message;
  AuthError(this.message);
}

// ─── Bloc ─────────────────────────────────────────────
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository repository;

  AuthBloc(this.repository) : super(AuthInitial()) {
    on<CheckSession>(_onCheckSession);
    on<RegisterSubmitted>(_onRegister);
    on<VerifyOtpSubmitted>(_onVerifyOtp);
    on<LoginSubmitted>(_onLogin);
    on<LogoutRequested>(_onLogout);
    on<ForgotPasswordSubmitted>(_onForgotPassword);
    on<ResetPasswordSubmitted>(_onResetPassword);
  }

  Future<void> _onCheckSession(CheckSession event, Emitter<AuthState> emit) async {
    final hasSession = await repository.hasSession();
    emit(hasSession ? Authenticated() : Unauthenticated());
  }

  Future<void> _onRegister(RegisterSubmitted event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final response = await repository.register(
        phone: event.phone,
        name: event.name,
        password: event.password,
        vehicle: event.vehicle,
      );
      // Extract OTP from response (temp - for testing without SMS)
      final data = response['data'] ?? response;
      final otp = data['otp']?.toString() ?? response['otp']?.toString();
      emit(RegistrationSuccess(event.phone, otp: otp));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onVerifyOtp(VerifyOtpSubmitted event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await repository.verifyOtp(phone: event.phone, otp: event.otp);
      emit(OtpVerified());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLogin(LoginSubmitted event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await repository.login(phone: event.phone, password: event.password);
      // Reset the interceptor guard flag so fresh tokens work
      sl<AuthInterceptor>().resetLogoutGuard();
      emit(Authenticated());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLogout(LogoutRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    if (!event.forceLocalOnly) {
      try {
        await repository.logout();
      } catch (_) {}
    }
    emit(Unauthenticated());
  }

  Future<void> _onForgotPassword(ForgotPasswordSubmitted event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final response = await repository.forgotPassword(phone: event.phone);
      final data = response['data'] ?? response;
      final otp = data['otp']?.toString() ?? response['otp']?.toString();
      emit(ForgotPasswordSent(event.phone, otp: otp));
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onResetPassword(ResetPasswordSubmitted event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      await repository.resetPassword(
        phone: event.phone,
        otp: event.otp,
        newPassword: event.newPassword,
      );
      emit(PasswordResetSuccess());
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }
}

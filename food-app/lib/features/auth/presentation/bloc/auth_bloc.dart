import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository_impl.dart';

// Events
abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object> get props => [];
}

class SendOtpRequested extends AuthEvent {
  final String email;
  const SendOtpRequested(this.email);
}

class VerifyOtpRequested extends AuthEvent {
  final String email;
  final String otp;
  const VerifyOtpRequested(this.email, this.otp);
}

class CheckAuthStatus extends AuthEvent {}
class LogoutRequested extends AuthEvent {}

// States
abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object> get props => [];
}

class AuthInitial extends AuthState {}
class Unauthenticated extends AuthState {}
class AuthLoading extends AuthState {}
class OtpSentSuccess extends AuthState {}
class AuthSuccess extends AuthState {
  final User user;
  final bool isNewUser;
  const AuthSuccess(this.user, {this.isNewUser = false});
  @override
  List<Object> get props => [user, isNewUser];
}
class AuthFailure extends AuthState {
  final String message;
  const AuthFailure(this.message);
}

// BLoC
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;

  AuthBloc(this.authRepository) : super(AuthInitial()) {
    on<CheckAuthStatus>((event, emit) async {
      final session = await authRepository.getAuthSession();
      if (session != null) {
        emit(AuthSuccess(session['user']));
      } else {
        emit(Unauthenticated());
      }
    });

    on<SendOtpRequested>((event, emit) async {
      emit(AuthLoading());
      try {
        await authRepository.sendOtp(event.email);
        emit(OtpSentSuccess());
      } catch (e) {
        emit(AuthFailure(e.toString()));
      }
    });

    on<VerifyOtpRequested>((event, emit) async {
      emit(AuthLoading());
      try {
        final result = await authRepository.verifyOtp(event.email, event.otp);
        final user = result['user'];
        final token = result['token'];
        final isNewUser = result['isNewUser'] ?? false;
        
        // Save session for persistence
        await authRepository.saveAuthSession(token, user);
        
        emit(AuthSuccess(user, isNewUser: isNewUser));
      } catch (e) {
        emit(AuthFailure(e.toString()));
      }
    });
    on<LogoutRequested>((event, emit) async {
      emit(AuthLoading());
      try {
        await authRepository.clearAuthSession();
        emit(Unauthenticated());
      } catch (e) {
        emit(AuthFailure(e.toString()));
      }
    });
  }
}

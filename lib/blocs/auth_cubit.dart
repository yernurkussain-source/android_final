import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/session_store.dart';
import '../services/user_repository.dart';
import 'auth_state.dart';

/// Login / sign-up with loading, error and success states.
class AuthCubit extends Cubit<AuthState> {
  /// [users] is null on web/Windows, where SQLite is not available
  /// (only the demo account works there).
  /// [restored] is the user remembered from the last run (secure storage).
  AuthCubit({this._users, this._session, AuthSuccess? restored})
      : super(restored ?? const AuthInitial());

  final UserRepository? _users;
  final SessionStore? _session;

  static const demoEmail = 'student@narxoz.kz';
  static const demoPassword = '123456';
  static const _delay = Duration(milliseconds: 1200);

  bool get canRegister => _users != null;
  bool get isLoggedIn => state is AuthSuccess;

  /// "Remember me" in one place: every success is saved, logout forgets it.
  @override
  void onChange(Change<AuthState> change) {
    super.onChange(change);
    final next = change.nextState;
    if (next is AuthSuccess) _session?.save(next);
    if (next is AuthInitial) _session?.clear();
  }

  static bool _validEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

  Future<void> login(String email, String password) async {
    if (state is AuthLoading) return;
    final mail = email.trim().toLowerCase();

    emit(const AuthLoading());
    await Future<void>.delayed(_delay);
    if (isClosed) return;

    if (mail.isEmpty || password.isEmpty) {
      return emit(const AuthError('Enter email and password.'));
    }
    if (mail == demoEmail && password == demoPassword) {
      return emit(AuthSuccess(mail.split('@').first, mail));
    }
    final user = await _users?.authenticate(mail, password);
    if (isClosed) return;
    emit(
      user == null
          ? const AuthError('Wrong email or password.')
          : AuthSuccess(user.name, user.email),
    );
  }

  Future<void> register(
    String name,
    String email,
    String password,
    String confirm,
  ) async {
    if (state is AuthLoading) return;
    final users = _users;
    final mail = email.trim().toLowerCase();
    final cleanName = name.trim();

    final problem = switch (true) {
      _ when users == null => 'Sign up needs the mobile app (SQLite).',
      _ when cleanName.isEmpty => 'Enter your name.',
      _ when !_validEmail(mail) => 'Enter a valid email.',
      _ when mail == demoEmail => 'This email is already registered.',
      _ when password.length < 6 => 'Password must be at least 6 characters.',
      _ when password != confirm => 'Passwords do not match.',
      _ => null,
    };
    if (problem != null) {
      // Equatable ignores a state equal to the current one; reset first so
      // the same error shows its SnackBar again.
      emit(const AuthInitial());
      return emit(AuthError(problem));
    }

    emit(const AuthLoading());
    try {
      final user = await users!.register(cleanName, mail, password);
      if (isClosed) return;
      emit(AuthSuccess(user.name, user.email));
    } on EmailTakenException {
      if (isClosed) return;
      emit(const AuthError('This email is already registered.'));
    }
  }

  void logout() => emit(const AuthInitial());
}

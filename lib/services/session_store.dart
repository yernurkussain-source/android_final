import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../blocs/auth_state.dart';

/// "Remember me": the signed-in user is kept in encrypted storage
/// (Keychain on iOS, KeyStore on Android), not in plain SharedPreferences.
class SessionStore {
  const SessionStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'auth_session';

  final FlutterSecureStorage _storage;

  /// Best effort: if storage fails, the user just logs in again next time.
  Future<void> save(AuthSuccess user) => _storage
      .write(
        key: _key,
        value: jsonEncode({'username': user.username, 'email': user.email}),
      )
      .catchError((Object _) {});

  /// Runs before runApp(): any failure must mean "logged out",
  /// never a crash on cold start.
  Future<AuthSuccess?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return null;
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return AuthSuccess(json['username'] as String, json['email'] as String);
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() => _storage.delete(key: _key).catchError((Object _) {});
}

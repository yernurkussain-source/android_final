import 'package:final_pro/blocs/auth_cubit.dart';
import 'package:final_pro/blocs/auth_state.dart';
import 'package:final_pro/services/user_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A fresh SQLite database in memory (runs on the PC, no emulator needed).
UserRepository memoryRepo() =>
    UserRepository(factory: databaseFactoryFfi, path: inMemoryDatabasePath);

/// Collects every state the cubit emits while [action] runs.
Future<List<AuthState>> statesOf(
  AuthCubit cubit,
  Future<void> Function() action,
) async {
  final states = <AuthState>[];
  final sub = cubit.stream.listen(states.add);
  await action();
  await Future<void>.delayed(Duration.zero);
  await sub.cancel();
  return states;
}

void main() {
  setUpAll(sqfliteFfiInit);

  group('UserRepository (SQLite)', () {
    test('register, then log in only with the right password', () async {
      final repo = memoryRepo();
      await repo.register('Azamat', 'aza@mail.kz', 'secret1');

      expect((await repo.authenticate('aza@mail.kz', 'secret1'))?.name,
          'Azamat');
      expect(await repo.authenticate('aza@mail.kz', 'wrong'), isNull);
      expect(await repo.authenticate('nobody@mail.kz', 'secret1'), isNull);
      await repo.close();
    });

    test('the same email cannot be registered twice', () async {
      final repo = memoryRepo();
      await repo.register('A', 'a@mail.kz', 'secret1');
      await expectLater(
        repo.register('B', 'a@mail.kz', 'secret2'),
        throwsA(isA<EmailTakenException>()),
      );
      await repo.close();
    });
  });

  group('AuthCubit', () {
    test('demo account: Loading -> Success', () async {
      final cubit = AuthCubit();
      final states = await statesOf(
        cubit,
        () => cubit.login(AuthCubit.demoEmail, AuthCubit.demoPassword),
      );
      expect(states.first, isA<AuthLoading>());
      expect(states.last, isA<AuthSuccess>());
      expect(cubit.isLoggedIn, isTrue);
      await cubit.close();
    });

    test('wrong password: Loading -> Error', () async {
      final cubit = AuthCubit(users: memoryRepo());
      final states =
          await statesOf(cubit, () => cubit.login('x@mail.kz', 'bad'));
      expect(states.last, isA<AuthError>());
      await cubit.close();
    });

    test('register validates the form and then logs in', () async {
      final cubit = AuthCubit(users: memoryRepo());

      await cubit.register('Dana', 'dana@mail.kz', '123', '123');
      expect(cubit.state, isA<AuthError>()); // too short

      await cubit.register('Dana', 'dana@mail.kz', 'secret1', 'secret1');
      expect(cubit.state, const AuthSuccess('Dana', 'dana@mail.kz'));

      cubit.logout();
      expect(cubit.state, isA<AuthInitial>());
      await cubit.close();
    });
  });
}

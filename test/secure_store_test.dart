import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/secure_store.dart';
import 'package:mocktail/mocktail.dart';

class MockStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late MockStorage storage;

  setUp(() => storage = MockStorage());

  test('with no keychain, nothing reaches the plugin', () async {
    var checks = 0;
    final store = KeychainSecureStore(
      storage: storage,
      available: () async {
        checks++;
        return false;
      },
    );
    expect(await store.read('k'), isNull);
    await store.delete('k');
    await expectLater(
      store.write('k', 'v'),
      throwsA(isA<KeychainUnavailable>()),
    );
    expect(checks, 1, reason: 'checked once');
    verifyZeroInteractions(storage);
  });

  test('with a keychain, calls go through', () async {
    when(() => storage.read(key: 'k')).thenAnswer((_) async => 'v');
    when(() => storage.write(key: 'k', value: 'v')).thenAnswer((_) async {});
    final store = KeychainSecureStore(
      storage: storage,
      available: () async => true,
    );
    expect(await store.read('k'), 'v');
    await store.write('k', 'v');
    verify(() => storage.write(key: 'k', value: 'v')).called(1);
  });

  test('a failing read gives null', () async {
    when(() => storage.read(key: 'k')).thenThrow(Exception('locked'));
    final store = KeychainSecureStore(
      storage: storage,
      available: () async => true,
    );
    expect(await store.read('k'), isNull);
  });
}

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lmd_partner/core/partner_draft_store.dart';

class _MemoryDraftStorage implements DraftStorageAdapter {
  String? value;
  bool failDelete = false;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String value) async {
    this.value = value;
  }

  @override
  Future<void> delete(String key) async {
    if (failDelete) {
      throw PlatformException(code: 'storage-failure');
    }
    value = null;
  }
}

void main() {
  test('secure draft store round-trips versioned registration data', () async {
    final storage = _MemoryDraftStorage();
    final store = PartnerDraftStore(storage: storage);
    final draft = <String, dynamic>{
      'version': 1,
      'email': 'partner@example.test',
      'fields': <String, String>{'firstName': 'Partner'},
      'rooms': <Map<String, Object>>[],
      'step': 2,
    };

    await store.write(draft);

    expect(await store.read(), draft);
  });

  test('unsupported draft versions fail explicitly', () async {
    final storage = _MemoryDraftStorage()..value = '{"version":2,"fields":{}}';

    await expectLater(
      PartnerDraftStore(storage: storage).read(),
      throwsFormatException,
    );
  });

  test('draft can be cleared', () async {
    final storage = _MemoryDraftStorage()..value = '{"version":1}';
    final store = PartnerDraftStore(storage: storage);

    await store.clear();

    expect(await store.read(), isNull);
  });

  test('logout clears the saved draft', () async {
    final storage = _MemoryDraftStorage()..value = '{"version":1}';
    final store = PartnerDraftStore(storage: storage);

    expect(await store.clearForLogout(), isTrue);
    expect(storage.value, isNull);
  });

  test('logout reports when the saved draft cannot be cleared', () async {
    final storage = _MemoryDraftStorage()
      ..value = '{"version":1}'
      ..failDelete = true;
    final store = PartnerDraftStore(storage: storage);

    expect(await store.clearForLogout(), isFalse);
    expect(storage.value, isNotNull);
  });
}

import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';

abstract interface class DraftStorageAdapter {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureDraftStorageAdapter implements DraftStorageAdapter {
  SecureDraftStorageAdapter({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
                resetOnError: true,
              ),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class PartnerDraftStore {
  PartnerDraftStore({DraftStorageAdapter? storage})
      : _storage = storage ?? SecureDraftStorageAdapter();

  static const _storageKey = 'lmd_partner_registration_draft_v1';
  final DraftStorageAdapter _storage;

  Future<Map<String, dynamic>?> read() async {
    final value = await _storage.read(_storageKey);
    if (value == null) return null;
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
      throw const FormatException('Unsupported registration draft format.');
    }
    return decoded;
  }

  Future<void> write(Map<String, dynamic> draft) =>
      _storage.write(_storageKey, jsonEncode(draft));

  Future<void> clear() => _storage.delete(_storageKey);

  Future<bool> clearForLogout() async {
    try {
      await clear();
      return true;
    } on PlatformException {
      return false;
    }
  }
}

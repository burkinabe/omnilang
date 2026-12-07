import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class ApiKeyStore {
  Future<String?> read();
  Future<void> save(String key);
  Future<void> clear();
}

/// Stores the user's Claude API key in the platform's secure storage (Android Keystore).
class SecureApiKeyStore implements ApiKeyStore {
  static const _key = 'anthropic_api_key';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);
  @override
  Future<void> save(String key) => _storage.write(key: _key, value: key.trim());
  @override
  Future<void> clear() => _storage.delete(key: _key);
}

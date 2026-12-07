import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'lookup.dart';

abstract class ApiKeyStore {
  Future<String?> read(AiProvider provider);
  Future<void> save(AiProvider provider, String key);
  Future<void> clear(AiProvider provider);

  /// Optional Claude workspace id, needed for API keys that are not scoped to a workspace.
  Future<String?> readWorkspace();
  Future<void> saveWorkspace(String id);

  Future<AiProvider> readProvider();
  Future<void> saveProvider(AiProvider provider);
}

/// Stores the user's API keys in the platform's secure storage (Android Keystore).
class SecureApiKeyStore implements ApiKeyStore {
  static const _workspaceKey = 'anthropic_workspace_id';
  static const _providerKey = 'ai_provider';
  final _storage = const FlutterSecureStorage();

  // Claude keeps its original storage key so existing installs keep their key.
  String _keyFor(AiProvider p) => p == AiProvider.claude ? 'anthropic_api_key' : 'gemini_api_key';

  @override
  Future<String?> read(AiProvider provider) => _storage.read(key: _keyFor(provider));
  @override
  Future<void> save(AiProvider provider, String key) => _storage.write(key: _keyFor(provider), value: key.trim());
  @override
  Future<void> clear(AiProvider provider) => _storage.delete(key: _keyFor(provider));
  @override
  Future<String?> readWorkspace() => _storage.read(key: _workspaceKey);
  @override
  Future<void> saveWorkspace(String id) =>
      id.trim().isEmpty ? _storage.delete(key: _workspaceKey) : _storage.write(key: _workspaceKey, value: id.trim());
  @override
  Future<AiProvider> readProvider() async {
    final v = await _storage.read(key: _providerKey);
    return AiProvider.values.where((p) => p.name == v).firstOrNull ?? AiProvider.claude;
  }

  @override
  Future<void> saveProvider(AiProvider provider) => _storage.write(key: _providerKey, value: provider.name);
}

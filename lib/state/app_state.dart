import 'package:material_ui/material_ui.dart';

import '../data/word_repository.dart';
import '../models/word.dart';
import '../services/api_key_store.dart';

class AppState extends ChangeNotifier {
  AppState({required this.repo, required this.keyStore, required this.settings, required this.hasKey});

  final WordRepository repo;
  final ApiKeyStore keyStore;
  Settings settings;
  bool hasKey;

  static Future<AppState> load(WordRepository repo, ApiKeyStore keyStore) async {
    return AppState(
      repo: repo,
      keyStore: keyStore,
      settings: await repo.getSettings(),
      hasKey: (await keyStore.read())?.isNotEmpty ?? false,
    );
  }

  Future<void> updateSettings(Settings s) async {
    await repo.saveSettings(s);
    settings = s;
    notifyListeners();
  }

  Future<void> saveKey(String key) async {
    await keyStore.save(key);
    hasKey = true;
    notifyListeners();
  }

  Future<void> clearKey() async {
    await keyStore.clear();
    hasKey = false;
    notifyListeners();
  }
}

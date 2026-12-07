import 'package:material_ui/material_ui.dart';

import '../data/word_repository.dart';
import '../models/word.dart';
import '../services/api_key_store.dart';
import '../services/lookup.dart';
import '../services/reminders.dart';
import '../services/voice_notes.dart';

class AppState extends ChangeNotifier {
  AppState({
    required this.repo,
    required this.keyStore,
    required this.notifier,
    required this.files,
    required this.settings,
    required this.hasKey,
    required this.provider,
    required this.reminder,
  });

  final WordRepository repo;
  final ApiKeyStore keyStore;
  final Notifier notifier;
  final AudioFiles files;
  Settings settings;
  bool hasKey;
  AiProvider provider;
  ReminderSettings reminder;

  static Future<AppState> load(WordRepository repo, ApiKeyStore keyStore, Notifier notifier, AudioFiles files) async {
    final provider = await keyStore.readProvider();
    return AppState(
      repo: repo,
      keyStore: keyStore,
      notifier: notifier,
      files: files,
      reminder: await repo.getReminderSettings(),
      settings: await repo.getSettings(),
      provider: provider,
      hasKey: (await keyStore.read(provider))?.isNotEmpty ?? false,
    );
  }

  Future<void> updateSettings(Settings s) async {
    await repo.saveSettings(s);
    settings = s;
    notifyListeners();
  }

  Future<void> setProvider(AiProvider p) async {
    await keyStore.saveProvider(p);
    provider = p;
    hasKey = (await keyStore.read(p))?.isNotEmpty ?? false;
    notifyListeners();
  }

  Future<void> saveKey(String key) async {
    await keyStore.save(provider, key);
    hasKey = true;
    notifyListeners();
  }

  Future<void> clearKey() async {
    await keyStore.clear(provider);
    hasKey = false;
    notifyListeners();
  }

  /// Reschedules reminders from the current due dates (app open, end of a review session).
  Future<void> refreshReminders() async {
    try {
      await syncReminders(reminder, notifier, repo.countDueBy);
    } catch (_) {
      // Reminders are best effort; never break the app because of them.
    }
  }

  /// Persists reminder settings and reschedules. Returns true if notification permission was denied.
  Future<bool> updateReminder(ReminderSettings r) async {
    reminder = r;
    await repo.saveReminderSettings(r);
    var denied = false;
    try {
      denied = (await syncReminders(r, notifier, repo.countDueBy)).permissionDenied;
    } catch (_) {
      denied = true;
    }
    if (denied) {
      reminder = r.copyWith(enabled: false);
      await repo.saveReminderSettings(reminder);
    }
    notifyListeners();
    return denied;
  }
}

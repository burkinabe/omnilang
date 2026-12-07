import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/app_database.dart';
import 'data/word_repository.dart';
import 'services/api_key_store.dart';
import 'services/audio_files.dart';
import 'services/local_notifier.dart';
import 'state/app_state.dart';
import 'ui/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await openAppDatabase();
  final state = await AppState.load(WordRepository(db), SecureApiKeyStore(), LocalNotifier(), await DeviceAudioFiles.create());
  state.refreshReminders(); // best effort, not awaited
  runApp(ChangeNotifierProvider.value(value: state, child: const OmnilangApp()));
}

class OmnilangApp extends StatelessWidget {
  const OmnilangApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Omnilang',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB)), useMaterial3: true),
      home: const HomeShell(),
    );
  }
}

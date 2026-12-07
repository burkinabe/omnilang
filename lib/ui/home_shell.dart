import 'package:material_ui/material_ui.dart';

import 'screens/history_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/review_screen.dart';
import 'screens/search_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/shadowing_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['Recherche', 'Révision', 'Shadowing', 'Progrès', 'Historique'];

  @override
  Widget build(BuildContext context) {
    final screens = [
      const SearchScreen(),
      ReviewScreen(active: _index == 1),
      ShadowingScreen(active: _index == 2),
      ProgressScreen(active: _index == 3),
      HistoryScreen(active: _index == 4),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Réglages',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search), label: 'Recherche'),
          NavigationDestination(icon: Icon(Icons.style), label: 'Révision'),
          NavigationDestination(icon: Icon(Icons.record_voice_over), label: 'Shadowing'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Progrès'),
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'Historique'),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'screens/notes_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/vault_screen.dart';
import 'theme/app_theme.dart';

class SafeNoteApp extends StatefulWidget {
  const SafeNoteApp({super.key});

  @override
  State<SafeNoteApp> createState() => _SafeNoteAppState();
}

class _SafeNoteAppState extends State<SafeNoteApp> {
  ThemeMode _themeMode = ThemeMode.light;
  int _selectedIndex = 0;
  bool _showSplash = true;
  int _splashRunId = 0;

  void _setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
  }

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  void _completeSplash() {
    if (!mounted) return;
    setState(() => _showSplash = false);
  }

  void _replaySplash() {
    setState(() {
      _splashRunId++;
      _showSplash = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      HomeScreen(
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
        onOpenNotes: () => setState(() => _selectedIndex = 1),
        onOpenVault: () => setState(() => _selectedIndex = 2),
      ),
      const NotesScreen(),
      const VaultScreen(),
      SettingsScreen(
        themeMode: _themeMode,
        onThemeModeChanged: _setThemeMode,
        onPreviewSplash: _replaySplash,
      ),
    ];

    final mainShell = Scaffold(
      key: const ValueKey('main-shell'),
      body: IndexedStack(index: _selectedIndex, children: destinations),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.note_alt_outlined),
            selectedIcon: Icon(Icons.note_alt_rounded),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.shield_outlined),
            selectedIcon: Icon(Icons.shield_rounded),
            label: 'Vault',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );

    return MaterialApp(
      title: 'SafeNote',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _showSplash
            ? SplashScreen(
                key: ValueKey('splash-$_splashRunId'),
                onComplete: _completeSplash,
              )
            : mainShell,
      ),
    );
  }
}

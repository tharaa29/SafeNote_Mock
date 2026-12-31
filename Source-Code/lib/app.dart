import 'package:material_ui/material_ui.dart';

import 'models/incident.dart';
import 'models/user_profile.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/notes_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/vault_screen.dart';
import 'services/app_preferences.dart';
import 'services/auth_service.dart';
import 'services/incident_service.dart';
import 'theme/app_theme.dart';

enum _LaunchStage { splash, onboarding, login, signup, ready }

class SafeNoteApp extends StatefulWidget {
  const SafeNoteApp({super.key});

  @override
  State<SafeNoteApp> createState() => _SafeNoteAppState();
}

class _SafeNoteAppState extends State<SafeNoteApp> {
  ThemeMode _themeMode = ThemeMode.light;
  int _selectedIndex = 0;
  _LaunchStage _stage = _LaunchStage.splash;
  bool _onboardingComplete = false;
  bool _isSignedIn = false;
  UserProfile? _userProfile;
  List<Incident> _incidents = const <Incident>[];
  int _splashRunId = 0;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final completed = await AppPreferences.isOnboardingComplete();
    final signedIn = await AuthService.isSignedIn();
    final profile = await AuthService.getUserProfile();
    final incidents = await IncidentService.loadIncidents();
    if (!mounted) return;
    setState(() {
      _onboardingComplete = completed;
      _isSignedIn = signedIn;
      _userProfile = signedIn ? profile : null;
      _incidents = incidents;
    });
  }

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
    setState(() {
      if (!_onboardingComplete) {
        _stage = _LaunchStage.onboarding;
      } else if (!_isSignedIn) {
        _stage = _LaunchStage.login;
      } else {
        _stage = _LaunchStage.ready;
      }
    });
  }

  void _completeOnboarding() {
    _onboardingComplete = true;
    AppPreferences.setOnboardingComplete(true);
    if (!mounted) return;
    setState(() {
      _stage = _isSignedIn ? _LaunchStage.ready : _LaunchStage.login;
    });
  }

  Future<void> _handleAuthenticated(String email) async {
    final profile = await AuthService.getUserProfile();
    if (!mounted) return;
    setState(() {
      _isSignedIn = true;
      _userProfile = profile ??
          UserProfile(
            fullName: '',
            username: '',
            email: email,
          );
      _selectedIndex = 0;
      _stage = _LaunchStage.ready;
    });
  }

  void _handleRegistered(UserProfile profile) {
    if (!mounted) return;
    setState(() {
      _isSignedIn = true;
      _userProfile = profile;
      _selectedIndex = 0;
      _stage = _LaunchStage.ready;
    });
  }

  Future<void> _handleSignOut() async {
    await AuthService.signOut();
    if (!mounted) return;
    setState(() {
      _isSignedIn = false;
      _userProfile = null;
      _stage = _LaunchStage.login;
    });
  }

  void _replaySplash() {
    setState(() {
      _splashRunId++;
      _stage = _LaunchStage.splash;
    });
  }

  void _replayOnboarding() {
    setState(() => _stage = _LaunchStage.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final destinations = <Widget>[
      HomeScreen(
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
        onOpenNotes: () => setState(() => _selectedIndex = 1),
        onOpenVault: () => setState(() => _selectedIndex = 2),
        incidents: _incidents,
        userProfile: _userProfile,
      ),
      const NotesScreen(),
      const VaultScreen(),
      SettingsScreen(
        themeMode: _themeMode,
        onThemeModeChanged: _setThemeMode,
        onPreviewSplash: _replaySplash,
        onPreviewOnboarding: _replayOnboarding,
        userProfile: _userProfile,
        onSignOut: _handleSignOut,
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

    final Widget activeScreen = switch (_stage) {
      _LaunchStage.splash => SplashScreen(
          key: ValueKey('splash-$_splashRunId'),
          onComplete: _completeSplash,
        ),
      _LaunchStage.onboarding => OnboardingScreen(
          key: const ValueKey('onboarding'),
          onComplete: _completeOnboarding,
        ),
      _LaunchStage.login => LoginScreen(
          key: const ValueKey('login'),
          onAuthenticated: _handleAuthenticated,
          onOpenSignup: () => setState(() => _stage = _LaunchStage.signup),
        ),
      _LaunchStage.signup => SignupScreen(
          key: const ValueKey('signup'),
          onRegistered: _handleRegistered,
          onOpenLogin: () => setState(() => _stage = _LaunchStage.login),
        ),
      _LaunchStage.ready => mainShell,
    };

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
        child: activeScreen,
      ),
    );
  }
}

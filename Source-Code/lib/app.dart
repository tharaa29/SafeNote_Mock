import 'package:material_ui/material_ui.dart';

import 'models/incident.dart';
import 'models/user_profile.dart';
import 'screens/add_incident_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/splash_screen.dart';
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
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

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

  Future<void> _handleAddIncident(Incident incident) async {
    final updated = <Incident>[incident, ..._incidents];
    setState(() {
      _incidents = updated;
      _selectedIndex = 1; // Switch to Reports tab
    });
    await IncidentService.saveIncidents(updated);
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text('${incident.id} added to Reports'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleUpdateIncident(Incident incident) async {
    final updated = _incidents
        .map((item) => item.id == incident.id ? incident : item)
        .toList();
    setState(() => _incidents = updated);
    await IncidentService.saveIncidents(updated);
  }

  Future<void> _handleDeleteIncident(String id) async {
    final index = _incidents.indexWhere((item) => item.id == id);
    if (index == -1) return;
    final removed = _incidents[index];
    final updated = List<Incident>.from(_incidents)..removeAt(index);
    setState(() => _incidents = updated);
    await IncidentService.saveIncidents(updated);

    _messengerKey.currentState?.clearSnackBars();
    _messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text('${removed.id} deleted'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            final restored = List<Incident>.from(_incidents);
            final insertAt = index.clamp(0, restored.length);
            restored.insert(insertAt, removed);
            setState(() => _incidents = restored);
            IncidentService.saveIncidents(restored);
          },
        ),
      ),
    );
  }

  int _nextIncidentNumber() {
    var maxNumber = 100;
    for (final item in _incidents) {
      final match = RegExp(r'(\d+)$').firstMatch(item.id);
      if (match != null) {
        final parsed = int.tryParse(match.group(1)!) ?? 0;
        if (parsed > maxNumber) maxNumber = parsed;
      }
    }
    return maxNumber + 1;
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
        onOpenReports: () => setState(() => _selectedIndex = 1),
        onOpenAdd: () => setState(() => _selectedIndex = 2),
        incidents: _incidents,
        userProfile: _userProfile,
        onUpdateIncident: _handleUpdateIncident,
        onDeleteIncident: _handleDeleteIncident,
      ),
      ReportsScreen(
        incidents: _incidents,
        onAddPressed: () => setState(() => _selectedIndex = 2),
        onUpdateIncident: _handleUpdateIncident,
        onDeleteIncident: _handleDeleteIncident,
      ),
      AddIncidentScreen(
        nextIncidentNumber: _nextIncidentNumber(),
        onSubmitIncident: _handleAddIncident,
        userProfile: _userProfile,
      ),
      ProfileScreen(
        themeMode: _themeMode,
        onThemeModeChanged: _setThemeMode,
        onPreviewSplash: _replaySplash,
        onPreviewOnboarding: _replayOnboarding,
        incidents: _incidents,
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
            icon: Icon(Icons.assessment_outlined),
            selectedIcon: Icon(Icons.assessment_rounded),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline_rounded),
            selectedIcon: Icon(Icons.add_circle_rounded),
            label: 'Add',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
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
      scaffoldMessengerKey: _messengerKey,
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

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:app_links/app_links.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/reset_password_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/onboarding_screen.dart';
import 'screens/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://qegmishkxzdlnhbjikpk.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFlZ21pc2hreHpkbG5oYmppa3BrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODM1ODIyMDUsImV4cCI6MjA5OTE1ODIwNX0.sVUUQ9FD5M-EYWkvZgp5bEBM5JuDHcVgmCVw_pBIdZM',
    authOptions: const FlutterAuthClientOptions(
      authFlowType: AuthFlowType.pkce,
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    _handleDeepLinks();
  }

  // Receives the reset link clicked in the email.
  Future<void> _handleDeepLinks() async {
    final appLinks = AppLinks();

    appLinks.uriLinkStream.listen((uri) {
      _processUri(uri);
    });

    final initialUri = await appLinks.getInitialLink();
    if (initialUri != null) _processUri(initialUri);
  }

  // Passes the URI to Supabase which extracts the reset token.
  Future<void> _processUri(Uri uri) async {
    try {
      await Supabase.instance.client.auth.getSessionFromUrl(uri);
    } catch (_) {
      // URL not related to authentication: ignore it silently.
    }
  }

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _AuthGate(),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _resetEnCours = false;

  @override
  void initState() {
    super.initState();
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery && mounted) {
        setState(() => _resetEnCours = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Reset link received: show the new password screen.
    if (_resetEnCours) return const ResetPasswordScreen();

    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) return const HomeScreen();

    // Not signed in: Splash → Onboarding → Login.
    return const WelcomeFlow();
  }
}

class WelcomeFlow extends StatefulWidget {
  const WelcomeFlow();

  @override
  State<WelcomeFlow> createState() => _WelcomeFlowState();
}

class _WelcomeFlowState extends State<WelcomeFlow> {
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _showSplash = false);
    });
  }

  void _goToLogin() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) return const SplashScreen();
    return OnboardingScreen(onDone: _goToLogin);
  }
}

import 'package:flutter/material.dart';
import 'package:money_manager/screens/auth/reset_password_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/auth/login_screen.dart';

final ValueNotifier<bool> darkModeNotifier = ValueNotifier<bool>(false);
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://qegmishkxzdlnhbjikpk.supabase.co',
     anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFlZ21pc2hreHpkbG5oYmppa3BrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODM1ODIyMDUsImV4cCI6MjA5OTE1ODIwNX0.sVUUQ9FD5M-EYWkvZgp5bEBM5JuDHcVgmCVw_pBIdZM',
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _darkMode = false;
  bool _isLoadingTheme = true;

  @override
  void initState() {
    super.initState();
    _chargerTheme();
  }

  // ============================================================
  // CHARGER LE MODE SOMBRE
  // ============================================================

  Future<void> _chargerTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final darkMode = prefs.getBool('dark_mode') ?? false;

      if (!mounted) return;

     darkModeNotifier.value = darkMode;

      setState(() {
        _darkMode = darkMode;
        _isLoadingTheme = false;
      });
    } catch (error) {
      debugPrint('Erreur chargement thème : $error');

      if (!mounted) return;

      setState(() {
        _darkMode = false;
        _isLoadingTheme = false;
      });
    }
  }

  // ============================================================
  // CHANGER LE MODE SOMBRE
  // ============================================================

 Future<void> _changerTheme() async {
    final nouveauMode = !_darkMode;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool('dark_mode', nouveauMode);

    if (!mounted) return;

    setState(() {
      _darkMode = nouveauMode;
    });
  }

  // ============================================================
  // THEME CLAIR
  // ============================================================

  ThemeData _themeClair() {
    return ThemeData(
      brightness: Brightness.light,
      useMaterial3: true,

      scaffoldBackgroundColor: const Color(0xFFF8FAFC),

      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF3B82F6),
        brightness: Brightness.light,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF3B82F6),
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      cardTheme: const CardThemeData(
        color: Colors.white,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFE2E8F0),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFE2E8F0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF3B82F6),
            width: 2,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // THEME SOMBRE
  // ============================================================

  ThemeData _themeSombre() {
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,

      scaffoldBackgroundColor: const Color(0xFF0F172A),

      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF3B82F6),
        brightness: Brightness.dark,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1E293B),
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      cardTheme: const CardThemeData(
        color: Color(0xFF1E293B),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1E293B),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF334155),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF334155),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF3B82F6),
            width: 2,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingTheme) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: Center(
            child: CircularProgressIndicator(
              color: const Color(0xFF3B82F6),
            ),
          ),
        ),
      );
    }

    final String urlActuelle = Uri.base.toString();

    final bool provientDeSupabaseRecovery =
        urlActuelle.contains('type=recovery') ||
        urlActuelle.contains('error_code=') ||
        urlActuelle.contains('recovery');

    return ValueListenableBuilder<bool>(
      valueListenable: darkModeNotifier,
      builder: (context, darkMode, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,

          theme: _themeClair(),

          darkTheme: _themeSombre(),

          themeMode: darkMode
              ? ThemeMode.dark
              : ThemeMode.light,

          home: const LoginScreen(),

          routes: {
            '/reset-password': (context) =>
                const ResetPasswordScreen(),
          },
        );
      },
    );
  }
}
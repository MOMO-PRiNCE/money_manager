import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/auth_service.dart';
import '../../widgets/auth_widgets.dart';

import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'onboarding_screen.dart';
import '../admin/admin_login_screen.dart';

import '../home/home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // ---------------------------------------------------------------------------
  // CONTRÔLEURS ET SERVICES
  // ---------------------------------------------------------------------------

  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final AuthService _authService = AuthService();

  // ---------------------------------------------------------------------------
  // ÉTAT
  // ---------------------------------------------------------------------------

  bool _isLoading = false;
  bool _showPassword = false;

  // ---------------------------------------------------------------------------
  // CONNEXION
  // ---------------------------------------------------------------------------

  Future<void> _signIn() async {
    // Vérification simple des champs
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Veuillez remplir tous les champs.',
            textAlign: TextAlign.center,
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );

      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      debugPrint('Sign in: starting...');

      await _authService.signInWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      debugPrint('Sign in: success');

      if (!mounted) return;

      debugPrint('Sign in: navigating to HomeScreen');

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const HomeScreen(),
        ),
      );
    } on AuthException catch (error) {
      debugPrint(
        'AuthException sign in: ${error.message}',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .hideCurrentSnackBar();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.message,
            textAlign: TextAlign.center,
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          width: 300,
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (error) {
      debugPrint(
        'Unexpected error sign in: $error',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .hideCurrentSnackBar();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Une erreur est survenue : $error',
            textAlign: TextAlign.center,
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // DISPOSE
  // ---------------------------------------------------------------------------

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // INTERFACE
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      icon: Icons.account_balance_wallet,
      subtitle: 'Take control of your finances',

      // -------------------------------------------------------------------------
      // RETOUR VERS ONBOARDING
      // -------------------------------------------------------------------------

      onBackPressed: () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => OnboardingScreen(
              onDone: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LoginScreen(),
                  ),
                );
              },
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,
        children: [
          // ---------------------------------------------------------------------
          // TITRE
          // ---------------------------------------------------------------------

          const Text(
            'Sign In',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),

          const SizedBox(height: 4),

          const Text(
            'Welcome! Log in to your account.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 30),

          // ---------------------------------------------------------------------
          // EMAIL
          // ---------------------------------------------------------------------

          AuthTextField(
            controller: _emailController,
            label: 'Email',
            icon: Icons.email,
            keyboardType:
                TextInputType.emailAddress,
          ),

          const SizedBox(height: 25),

          // ---------------------------------------------------------------------
          // MOT DE PASSE
          // ---------------------------------------------------------------------

          AuthTextField(
            controller: _passwordController,
            label: 'Password',
            icon: Icons.lock,
            obscureText: !_showPassword,
            suffixIcon: IconButton(
              icon: Icon(
                _showPassword
                    ? Icons.visibility_off
                    : Icons.visibility,
                color: Colors.grey,
              ),
              onPressed: () {
                setState(() {
                  _showPassword =
                      !_showPassword;
                });
              },
            ),
          ),

          // ---------------------------------------------------------------------
          // MOT DE PASSE OUBLIÉ
          // ---------------------------------------------------------------------

          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const ForgotPasswordScreen(),
                  ),
                );
              },
              child: const Text(
                'Forgot password?',
                style: TextStyle(
                  color: Colors.blueAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),

          const SizedBox(height: 15),

          // ---------------------------------------------------------------------
          // BOUTON CONNEXION
          // ---------------------------------------------------------------------

          AuthGradientButton(
            label: 'Sign In',
            isLoading: _isLoading,
            onPressed: _signIn,
          ),

          const SizedBox(height: 25),

          // ---------------------------------------------------------------------
          // INSCRIPTION
          // ---------------------------------------------------------------------

          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const RegisterScreen(),
                ),
              );
            },
            child: const Text(
              "Don't have an account? Sign up",
            ),
          ),

          // ---------------------------------------------------------------------
          // ACCÈS ADMINISTRATEUR
          // ---------------------------------------------------------------------

          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius:
                  BorderRadius.circular(12),
            ),
            child: TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const AdminLoginScreen(),
                  ),
                );
              },
              icon: const Icon(
                Icons.admin_panel_settings_outlined,
                color: Colors.black54,
                size: 20,
              ),
              label: const Text(
                'Admin access',
                style: TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),
              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(
                  vertical: 16,
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
 
import '../auth/login_screen.dart';
import 'admin_dashboard_screen.dart';
 
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});
 
  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}
 
class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
 
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
 
  bool _isLoading = false;
  bool _showPassword = false;
 
  static const Color _background = Color(0xFFF0F6FF);
  static const Color _fieldFill = Color(0xFFF8FAFC);
  static const Color _blue = Color(0xFF3B82F6);
  static const Color _blueDark = Color(0xFF1D4ED8);
  static const Color _blueLight = Color(0xFF60A5FA);
  static const Color _indigo = Color(0xFF6366F1);
  static const Color _text = Color(0xFF0F172A);
  static const Color _secondary = Color(0xFF64748B);
  static const Color _red = Color(0xFFEF4444);
  static const Color _green = Color(0xFF10B981);
 
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
 
  void _showMessage(
    String message, {
    bool success = false,
  }) {
    if (!mounted) return;
 
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
 
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: success ? _green : _red,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
 
  Future<void> _loginAdmin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
 
    if (email.isEmpty) {
      _showMessage(
        'Please enter your admin email.',
      );
      return;
    }
 
    if (password.isEmpty) {
      _showMessage(
        'Please enter your password.',
      );
      return;
    }
 
    if (_isLoading) {
      return;
    }
 
    setState(() {
      _isLoading = true;
    });
 
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
 
      final user = response.user;
 
      if (user == null) {
        throw Exception(
          'Authentication failed.',
        );
      }
 
      debugPrint(
        'Admin login - User ID: ${user.id}',
      );
 
      final result = await _supabase.rpc('is_admin');
 
      final bool isAdmin = result == true;
 
      debugPrint(
        'Admin verification: $isAdmin',
      );
 
      if (!isAdmin) {
        await _supabase.auth.signOut();
 
        if (!mounted) return;
 
        _showMessage(
          'Access denied. This account is not an administrator.',
        );
 
        return;
      }
 
      if (!mounted) return;
 
      _showMessage(
        'Admin login successful.',
        success: true,
      );
 
      await Future.delayed(
        const Duration(
          milliseconds: 500,
        ),
      );
 
      if (!mounted) return;
 
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const AdminDashboardScreen(),
        ),
      );
    } on AuthException catch (error) {
      debugPrint(
        'ADMIN AUTH ERROR: ${error.message}',
      );
 
      if (!mounted) return;
 
      String message = 'Unable to sign in.';
 
      if (error.message.toLowerCase().contains('invalid login credentials')) {
        message = 'Incorrect email or password.';
      } else if (error.message.toLowerCase().contains('email not confirmed')) {
        message = 'Please confirm your email address first.';
      }
 
      _showMessage(message);
    } catch (error, stackTrace) {
      debugPrint(
        'ADMIN LOGIN ERROR: $error',
      );
 
      debugPrint(
        'STACK TRACE: $stackTrace',
      );
 
      if (!mounted) return;
 
      _showMessage(
        'An error occurred while signing in.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
 
  void _backToApplication() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }
 
  Widget _buildCircle(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.08),
      ),
    );
  }
 
  Widget _buildHeader() {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(28),
      ),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _blue,
              _blueDark,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -50,
              right: -40,
              child: _buildCircle(170),
            ),
            Positioned(
              bottom: -50,
              left: -40,
              child: _buildCircle(130),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _isLoading ? null : _backToApplication,
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'MoneyManager',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Restricted administrator access',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
 
  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: _secondary,
        fontSize: 16,
      ),
      prefixIcon: Icon(
        icon,
        size: 22,
        color: _secondary,
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: _fieldFill,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 20,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: _blue,
          width: 1.5,
        ),
      ),
    );
  }
 
  Widget _buildEmailField() {
    return TextField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      style: const TextStyle(
        color: _text,
        fontSize: 16,
      ),
      decoration: _fieldDecoration(
        hint: 'Email',
        icon: Icons.email,
      ),
      onSubmitted: (_) {
        FocusScope.of(context).nextFocus();
      },
    );
  }
 
  Widget _buildPasswordField() {
    return TextField(
      controller: _passwordController,
      obscureText: !_showPassword,
      textInputAction: TextInputAction.done,
      style: const TextStyle(
        color: _text,
        fontSize: 16,
      ),
      decoration: _fieldDecoration(
        hint: 'Password',
        icon: Icons.lock,
        suffix: IconButton(
          onPressed: () {
            setState(() {
              _showPassword = !_showPassword;
            });
          },
          icon: Icon(
            _showPassword ? Icons.visibility_off : Icons.visibility,
            size: 22,
            color: _secondary,
          ),
        ),
      ),
      onSubmitted: (_) {
        _loginAdmin();
      },
    );
  }
 
  Widget _buildLoginButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              _blue,
              _indigo,
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _blue.withValues(alpha: 0.30),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _loginAdmin,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.2,
                  ),
                )
              : const Text(
                  'Access Admin Panel',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      ),
    );
  }
 
  Widget _buildCard() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 540),
      padding: const EdgeInsets.fromLTRB(30, 30, 30, 26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: _blueDark.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Administrator Login',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _text,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Sign in with your admin account.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _secondary,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 32),
          _buildEmailField(),
          const SizedBox(height: 18),
          _buildPasswordField(),
          const SizedBox(height: 26),
          _buildLoginButton(),
          const SizedBox(height: 22),
          Center(
            child: TextButton(
              onPressed: _isLoading ? null : _backToApplication,
              child: const Text(
                '← Back to Application',
                style: TextStyle(
                  color: _blue,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 46,
            decoration: BoxDecoration(
              color: _fieldFill,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.admin_panel_settings_outlined,
                  size: 20,
                  color: _secondary,
                ),
                SizedBox(width: 8),
                Text(
                  'Authorized administrator only',
                  style: TextStyle(
                    color: _secondary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeader(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 36, 16, 32),
                child: Center(
                  child: _buildCard(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
 
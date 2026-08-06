import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../widgets/auth_widgets.dart';
import 'login_screen.dart';
import '../home/home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedCurrency = 'XAF';
  final _customCurrencyController = TextEditingController();
  bool _showCustomCurrency = false;
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) {
      debugPrint('Sign up: FORM VALIDATION FAILED');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final fullName = _nameController.text.trim();
      final phone = _phoneController.text.trim();
      final currency = _showCustomCurrency
          ? _customCurrencyController.text.trim()
          : _selectedCurrency;

      debugPrint('Sign up: sending signUp to Supabase...');
      final emailTrim = _emailController.text.trim();
      debugPrint('Email trimmed length=${emailTrim.length} content="$emailTrim"');
      final response = await Supabase.instance.client.auth.signUp(
        email: emailTrim,
        password: _passwordController.text.trim(),
        data: {
          'full_name': fullName,
          'phone': phone,
          'currency': currency,
        },
      );
      debugPrint('Sign up: response received, user=${response.user?.email} session=${response.session != null}');

      final user = response.user;

      // Fill the profile in the database. Isolated in its own try/catch so
      // the signup NEVER fails if the profiles table is not ready.
      if (user != null) {
        try {
          await Supabase.instance.client
              .from('profiles')
              .upsert({
                'id': user.id,
                'full_name': fullName,
                'phone': phone,
                'currency': currency,
              })
              .select();
        } catch (e) {
          debugPrint('Error creating profile: $e');
        }
      }

      if (!mounted) return;

      if (response.session != null) {
        // Account created AND auto signed in.
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      } else {
        // Email confirmation required.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Account created! Check your inbox to confirm your email.',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } on AuthException catch (error) {
      debugPrint('AuthException: ${error.message}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message), backgroundColor: Colors.red),
        );
      }
    } catch (error, stack) {
      debugPrint('Unexpected error: $error\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _customCurrencyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      icon: Icons.person_add_alt_1,
      subtitle: 'Join MoneyManager',
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Create an account',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 4),
            const Text(
              'Start managing your finances.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 30),
            AuthTextField(
              controller: _nameController,
              label: 'Full name',
              icon: Icons.person_outline,
              validator: (val) => val == null || val.trim().isEmpty ? 'Please enter your name' : null,
            ),
            const SizedBox(height: 20),
            AuthTextField(
              controller: _emailController,
              label: 'Email address',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (val) => val == null || val.trim().isEmpty ? 'Please enter an email address' : null,
            ),
            const SizedBox(height: 20),
            AuthTextField(
              controller: _passwordController,
              label: 'Password',
              icon: Icons.lock_outline,
              obscureText: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 20,
                  color: Colors.grey,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
              validator: (val) => val == null || val.length < 6 ? 'Password must be at least 6 characters' : null,
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              value: _selectedCurrency,
              decoration: authInputDecoration(
                icon: Icons.monetization_on_outlined,
                label: 'Currency',
              ),
              items: const [
                DropdownMenuItem(value: 'XOF', child: Text('CFA Franc (XOF)')),
                DropdownMenuItem(value: 'XAF', child: Text('CFA Franc (XAF)')),
                DropdownMenuItem(value: 'GNF', child: Text('Guinean Franc (GNF)')),
                DropdownMenuItem(value: 'EUR', child: Text('Euro (€)')),
                DropdownMenuItem(value: 'USD', child: Text('US Dollar (\$)')),
                DropdownMenuItem(value: 'AUTRE', child: Text('Other (enter manually)')),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedCurrency = val;
                    // Show the manual input when "AUTRE" is selected.
                    _showCustomCurrency = (val == 'AUTRE');
                  });
                }
              },
            ),

            // Dynamic text field shown ONLY when "Other" is selected.
            if (_showCustomCurrency) ...[
              const SizedBox(height: 12),
              AuthTextField(
                controller: _customCurrencyController,
                label: 'Custom currency',
                icon: Icons.edit_note,
                hintText: 'e.g. CAD, Dirham...',
                validator: (val) => val == null || val.trim().isEmpty ? 'Please enter your currency' : null,
              ),
            ],
            const SizedBox(height: 20),
            AuthTextField(
              controller: _phoneController,
              label: 'Phone number',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (val) => val == null || val.trim().isEmpty ? 'Please enter your phone number' : null,
            ),
            const SizedBox(height: 32),
            AuthGradientButton(
              label: 'Create my account',
              isLoading: _isLoading,
              onPressed: _signUp,
            ),
            const SizedBox(height: 20),
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginScreen()),
                  );
                },
                child: RichText(
                  text: TextSpan(
                    text: 'Already have an account? ',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                    children: [
                      TextSpan(
                        text: 'Sign in',
                        style: TextStyle(color: Color(0xFF3B82F6), fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

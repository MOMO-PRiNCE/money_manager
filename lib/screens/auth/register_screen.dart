import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login_screen.dart';
import '../home/home_screen.dart';
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}
class _RegisterScreenState extends State<RegisterScreen> {
  final _nomController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _monnaieSelectionnee = 'XAF';
  final _monnaiePersoController = TextEditingController();
  bool _afficherChampSaisieLibre = false;
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _obscurePassword = true;
  Future<void> _inscription() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
final response = await Supabase.instance.client.auth.signUp(
  email: _emailController.text.trim(),
  password: _passwordController.text.trim(),
  data: {
    'full_name': _nomController.text.trim(),
    'phone': _telephoneController.text.trim(),
  },
);

final user = response.user;

if (user != null) {
  await Supabase.instance.client.from('profiles').insert({
    'id': user.id,
    'full_name': _nomController.text.trim(),
    'phone': _telephoneController.text.trim(),
    'currency': _afficherChampSaisieLibre
        ? _monnaiePersoController.text.trim()
        : _monnaieSelectionnee,
  });
}
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Inscription réussie ! Vérifiez votre boite mail.')),
        );
        if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Inscription reussie ! Bienvenu.')),
          );
          Navigator.pushReplacement(
           context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
         );
      }
      }
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar (content: Text(error.message), backgroundColor:Colors.red),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Une inattendue est survenue.'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
  @override
  void dispose() {
    _nomController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _telephoneController.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    const bleuMaquette = Color(0xFF3B82F6);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 450),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Céer un compte',
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'commencez a gerer vos finances.',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 36),
                    const Text('nom complet', style: TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nomController,
                      decoration: InputDecoration(
                        hintText: '',
                        prefixIcon: const Icon(Icons.person_outline, size: 20),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.black12), 
                        ),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty ?'Veuillez entrer votre nom': null,

                    ),
                    const SizedBox(height: 20),
                    const Text('Adresse e-mail', style: TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        hintText:'',
                        prefixIcon: const Icon(Icons.email_outlined, size: 20),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.black12),
                        ),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (val) => val == null || val.trim().isEmpty ? 'veuillez entrer un email' : null,
                    ),
                    const SizedBox(height: 20),
                    const Text('Mot de passe', style: TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        hintText: 'Min. 6caracteres',
                        prefixIcon: const Icon(Icons.lock_outline, size: 20),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_outlined: Icons.visibility_off_outlined,
                            size: 20,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.black12),
                        ),
                      ),
                      validator: (val) => val == null || val.length < 6 ? 'Le mot de passe doit contenir au moins 6 caracteres': null,

                    ),
                    // 5. Sélection de la Monnaie (Mixte : Liste + Saisie libre)
                    const Text('Devise / Monnaie', style: TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _monnaieSelectionnee,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.monetization_on_outlined, size: 20),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.black12),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'XOF', child: Text('Franc CFA (XOF)')),
                        DropdownMenuItem(value: 'XAF', child: Text('Franc CFA (XAF)')),
                        DropdownMenuItem(value: 'GNF', child: Text('Franc Guinéen (GNF)')),
                        DropdownMenuItem(value: 'EUR', child: Text('Euro (€)')),
                        DropdownMenuItem(value: 'USD', child: Text('Dollar (\$)')),
                        DropdownMenuItem(value: 'AUTRE', child: Text(' Autre (Saisir manuellement)')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _monnaieSelectionnee = val;
                            // Si l'utilisateur choisit "AUTRE", on active l'affichage du champ texte
                            _afficherChampSaisieLibre = (val == 'AUTRE');
                          });
                        }
                      },
                    ),

                    // Champ de texte dynamique qui apparaît UNIQUEMENT si "Autre" est sélectionné
                    if (_afficherChampSaisieLibre) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _monnaiePersoController,
                        decoration: InputDecoration(
                          hintText: 'Entrez le symbole ou code (Ex: CAD, Dirham...)',
                          prefixIcon: const Icon(Icons.edit_note, size: 20),
                          filled: true,
                          fillColor: const Color(0xFFF9FAFB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color:   Colors.black12),
                          ),
                        ),
                        validator: (val) => val == null || val.trim().isEmpty ? 'Veuillez saisir votre devise' : null,
                      ),
                    ],
                    const SizedBox(height: 32),
                    const SizedBox(height: 20),
                    const Text('Numero de telephone', style: TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _telephoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        hintText: '',
                        prefixIcon: const Icon(Icons.phone_outlined,size: 20),
                        filled: true,
                        fillColor: const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color:Colors.black12),
                        ),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty ?'Veuillez entrer votre numero de telephone': null,             
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null: _inscription,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: bleuMaquette,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0, 
                      ),
                      child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      :const Text('créer mon compte', style: TextStyle(fontSize:16, fontWeight: FontWeight.w600)),

                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: TextButton(
                        onPressed: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (context) => const LoginScreen()),
                          );
                        },
                        child: RichText(
                          text: const TextSpan(
                            text: 'Déja un compte ?',
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                            children: [
                              TextSpan(
                                text: 'Se connecter',
                                style: TextStyle(color: bleuMaquette, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),  
        ),
      ),
    );
  }
}
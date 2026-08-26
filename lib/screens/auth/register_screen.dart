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
  final _formKey = GlobalKey<FormState>();

  // ================================================================
  // CONTROLLERS
  // ================================================================

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _customCurrencyController = TextEditingController();

  // ================================================================
  // ÉTAT
  // ================================================================

  String _selectedCurrency = 'XAF';

  bool _showCustomCurrency = false;

  bool _isLoading = false;

  bool _isLoadingProfile = true;

  bool _obscurePassword = true;

  // Vrai lorsque RegisterScreen est utilisé pour modifier
  // le profil d'un utilisateur déjà connecté.
  bool _isEditingProfile = false;

  // ================================================================
  // SUPABASE
  // ================================================================

  final SupabaseClient _supabase = Supabase.instance.client;

  // ================================================================
  // INITIALISATION
  // ================================================================

  @override
  void initState() {
    super.initState();

    _loadExistingUser();
  }

  // ================================================================
  // DÉTECTER SI C'EST UNE MODIFICATION DE PROFIL
  // ================================================================

  Future<void> _loadExistingUser() async {
    try {
      final user = _supabase.auth.currentUser;

      // ------------------------------------------------------------
      // AUCUN UTILISATEUR CONNECTÉ
      // ------------------------------------------------------------

      if (user == null) {
        if (mounted) {
          setState(() {
            _isEditingProfile = false;
            _isLoadingProfile = false;
          });
        }

        return;
      }

      // ------------------------------------------------------------
      // UTILISATEUR CONNECTÉ
      // ------------------------------------------------------------
      // Cela signifie que RegisterScreen est ouvert depuis le profil.
      //
      // On ne crée donc PAS un nouveau compte.
      // On récupère les informations existantes.
      // ------------------------------------------------------------

      Map<String, dynamic>? profile;

      try {
        profile = await _supabase
            .from('profiles')
            .select('full_name, phone, currency')
            .eq('id', user.id)
            .maybeSingle();
      } catch (e) {
        debugPrint('Erreur récupération profil : $e');
      }

      // Informations provenant du profil
      final profileName = profile?['full_name']?.toString() ?? '';
      final profilePhone = profile?['phone']?.toString() ?? '';
      final profileCurrency = profile?['currency']?.toString() ?? '';

      // Informations provenant de Supabase Auth
      final metadata = user.userMetadata ?? {};

      final metadataName =
          metadata['full_name']?.toString() ??
          metadata['name']?.toString() ??
          '';

      final metadataPhone = metadata['phone']?.toString() ?? '';

      final metadataCurrency = metadata['currency']?.toString() ?? '';

      // ------------------------------------------------------------
      // PRIORITÉ :
      // 1. profiles
      // 2. metadata
      // ------------------------------------------------------------

      final fullName =
          profileName.isNotEmpty ? profileName : metadataName;

      final phone =
          profilePhone.isNotEmpty ? profilePhone : metadataPhone;

      final currency =
          profileCurrency.isNotEmpty
              ? profileCurrency
              : metadataCurrency;

      if (!mounted) return;

      setState(() {
        _isEditingProfile = true;

        _nameController.text = fullName;

        _phoneController.text = phone;

        _emailController.text = user.email ?? '';

        // ----------------------------------------------------------
        // Gestion de la devise
        // ----------------------------------------------------------

        const availableCurrencies = [
          'XOF',
          'XAF',
          'GNF',
          'EUR',
          'USD',
        ];

        if (availableCurrencies.contains(currency)) {
          _selectedCurrency = currency;
          _showCustomCurrency = false;
        } else if (currency.isNotEmpty) {
          _selectedCurrency = 'AUTRE';
          _showCustomCurrency = true;
          _customCurrencyController.text = currency;
        } else {
          _selectedCurrency = 'XAF';
          _showCustomCurrency = false;
        }

        _isLoadingProfile = false;
      });
    } catch (e, stack) {
      debugPrint('Erreur chargement utilisateur : $e');
      debugPrint('$stack');

      if (mounted) {
        setState(() {
          _isLoadingProfile = false;
        });
      }
    }
  }

  // ================================================================
  // CRÉER UN NOUVEAU COMPTE
  // ================================================================

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final fullName = _nameController.text.trim();
      final phone = _phoneController.text.trim();
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      final currency = _getSelectedCurrency();

      debugPrint('Création du compte...');
      debugPrint('Email : $email');
      debugPrint('Nom : $fullName');
      debugPrint('Téléphone : $phone');
      debugPrint('Devise : $currency');

      // ------------------------------------------------------------
      // CRÉATION DU COMPTE SUPABASE AUTH
      // ------------------------------------------------------------

      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
          'phone': phone,
          'currency': currency,
        },
      );

      final user = response.user;

      if (user == null) {
        throw Exception(
          'Le compte n’a pas pu être créé.',
        );
      }

      debugPrint(
        'Utilisateur créé : ${user.id}',
      );

      // ------------------------------------------------------------
      // CRÉATION / MISE À JOUR DU PROFIL
      // ------------------------------------------------------------

      try {
        await _supabase.from('profiles').upsert({
          'id': user.id,
          'full_name': fullName,
          'phone': phone,
          'currency': currency,
        });

        debugPrint('Profil créé avec succès.');
      } catch (e) {
        debugPrint(
          'Erreur création profil : $e',
        );
      }

      if (!mounted) return;

      // ------------------------------------------------------------
      // SESSION DISPONIBLE
      // ------------------------------------------------------------

      if (response.session != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Compte créé avec succès.',
            ),
            backgroundColor: Colors.green,
          ),
        );

        // ----------------------------------------------------------
        // REDIRECTION AUTOMATIQUE VERS ACCUEIL
        // ----------------------------------------------------------

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => const HomeScreen(),
          ),
          (route) => false,
        );
      } else {
        // ----------------------------------------------------------
        // CONFIRMATION EMAIL ACTIVÉE
        // ----------------------------------------------------------

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Compte créé. Vérifiez votre boîte mail pour confirmer votre adresse.',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } on AuthException catch (error) {
      debugPrint(
        'AuthException : ${error.message}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (error, stack) {
      debugPrint(
        'Erreur création compte : $error',
      );
      debugPrint('$stack');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Erreur : $error',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ================================================================
  // MODIFIER LE PROFIL EXISTANT
  // ================================================================

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Aucun utilisateur connecté.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }

      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final fullName = _nameController.text.trim();
      final phone = _phoneController.text.trim();
      final email = _emailController.text.trim();

      final currency = _getSelectedCurrency();

      // ------------------------------------------------------------
      // 1. MISE À JOUR DU PROFIL DANS LA TABLE profiles
      // ------------------------------------------------------------

      await _supabase.from('profiles').upsert({
        'id': user.id,
        'full_name': fullName,
        'phone': phone,
        'currency': currency,
      });

      debugPrint(
        'Table profiles mise à jour.',
      );

      // ------------------------------------------------------------
      // 2. MISE À JOUR DES MÉTADONNÉES SUPABASE AUTH
      // ------------------------------------------------------------

      final currentEmail = user.email ?? '';

      final emailChanged =
          email.isNotEmpty &&
          email.toLowerCase() != currentEmail.toLowerCase();

      await _supabase.auth.updateUser(
        UserAttributes(
          email: emailChanged ? email : null,
          data: {
            'full_name': fullName,
            'phone': phone,
            'currency': currency,
          },
        ),
      );

      debugPrint(
        'Informations Auth mises à jour.',
      );

      if (!mounted) return;

      // ------------------------------------------------------------
      // MESSAGE DE SUCCÈS
      // ------------------------------------------------------------

      if (emailChanged) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Profil mis à jour. Un email de confirmation peut être envoyé pour le changement d’adresse.',
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Profil mis à jour avec succès.',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }

      // ------------------------------------------------------------
      // RETOUR À L'ÉCRAN PRÉCÉDENT
      // ------------------------------------------------------------

      await Future.delayed(
        const Duration(milliseconds: 700),
      );

      if (!mounted) return;

      Navigator.pop(context);
    } on AuthException catch (error) {
      debugPrint(
        'Erreur Auth lors de la modification : ${error.message}',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (error, stack) {
      debugPrint(
        'Erreur modification profil : $error',
      );

      debugPrint('$stack');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Impossible de modifier le profil : $error',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ================================================================
  // RÉCUPÉRER LA DEVISE
  // ================================================================

  String _getSelectedCurrency() {
    if (_showCustomCurrency) {
      return _customCurrencyController.text.trim();
    }

    return _selectedCurrency;
  }

  // ================================================================
  // VALIDATION DE LA DEVISE
  // ================================================================

  String? _validateCurrency(String? value) {
    if (_showCustomCurrency) {
      if (value == null || value.trim().isEmpty) {
        return 'Veuillez entrer votre devise';
      }
    }

    return null;
  }

  // ================================================================
  // DISPOSE
  // ================================================================

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _customCurrencyController.dispose();

    super.dispose();
  }

  // ================================================================
  // BUILD
  // ================================================================

  @override
  Widget build(BuildContext context) {
    // --------------------------------------------------------------
    // Pendant le chargement du profil existant
    // --------------------------------------------------------------

    if (_isLoadingProfile) {
      return const Scaffold(
        backgroundColor: Color(0xFFEFF6FF),
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF3B82F6),
          ),
        ),
      );
    }

    return AuthScaffold(
      // ------------------------------------------------------------
      // DESIGN DU HEADER
      // ------------------------------------------------------------

      icon: _isEditingProfile
          ? Icons.manage_accounts_outlined
          : Icons.person_add_alt_1,

      subtitle: _isEditingProfile
          ? 'Modifiez vos informations'
          : 'Rejoignez MoneyManager',

      // ------------------------------------------------------------
      // BOUTON RETOUR
      // ------------------------------------------------------------

      onBackPressed: () {
        Navigator.pop(context);
      },

      child: Form(
        key: _formKey,

        autovalidateMode:
            AutovalidateMode.onUserInteraction,

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [
            // ========================================================
            // TITRE
            // ========================================================

            Text(
              _isEditingProfile
                  ? 'Modifier mon profil'
                  : 'Créer un compte',

              textAlign: TextAlign.center,

              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),

            const SizedBox(height: 4),

            Text(
              _isEditingProfile
                  ? 'Modifiez uniquement les informations souhaitées.'
                  : 'Commencez à gérer vos finances simplement.',

              textAlign: TextAlign.center,

              style: const TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 30),

            // ========================================================
            // NOM COMPLET
            // ========================================================

            AuthTextField(
              controller: _nameController,

              label: 'Nom complet',

              icon: Icons.person_outline,

              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Veuillez entrer votre nom';
                }

                return null;
              },
            ),

            const SizedBox(height: 20),

            // ========================================================
            // EMAIL
            // ========================================================

            AuthTextField(
              controller: _emailController,

              label: 'Adresse email',

              icon: Icons.email_outlined,

              keyboardType:
                  TextInputType.emailAddress,

              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Veuillez entrer une adresse email';
                }

                final email = value.trim();

                if (!email.contains('@') ||
                    !email.contains('.')) {
                  return 'Adresse email invalide';
                }

                return null;
              },
            ),

            const SizedBox(height: 20),

            // ========================================================
            // MOT DE PASSE
            // ========================================================
            //
            // IMPORTANT :
            //
            // Ce champ apparaît UNIQUEMENT pendant la création
            // d'un nouveau compte.
            //
            // Il n'apparaît PAS lorsque l'utilisateur modifie
            // son profil.
            //
            // Pour modifier le mot de passe :
            //
            // Profil
            //    ↓
            // Modifier le mot de passe
            //    ↓
            // ResetPasswordScreen
            //
            // ========================================================

            if (!_isEditingProfile) ...[
              AuthTextField(
                controller: _passwordController,

                label: 'Mot de passe',

                icon: Icons.lock_outline,

                obscureText: _obscurePassword,

                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,

                    size: 20,

                    color: Colors.grey,
                  ),

                  onPressed: () {
                    setState(() {
                      _obscurePassword =
                          !_obscurePassword;
                    });
                  },
                ),

                validator: (value) {
                  if (value == null ||
                      value.isEmpty) {
                    return 'Veuillez entrer un mot de passe';
                  }

                  if (value.length < 6) {
                    return 'Le mot de passe doit contenir au moins 6 caractères';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),
            ],

            // ========================================================
            // DEVISE
            // ========================================================

            DropdownButtonFormField<String>(
              initialValue: _selectedCurrency,

              decoration: authInputDecoration(
                icon:
                    Icons.monetization_on_outlined,
                label: 'Devise',
              ),

              items: const [
                DropdownMenuItem(
                  value: 'XOF',
                  child: Text(
                    'Franc CFA (XOF)',
                  ),
                ),

                DropdownMenuItem(
                  value: 'XAF',
                  child: Text(
                    'Franc CFA (XAF)',
                  ),
                ),

                DropdownMenuItem(
                  value: 'GNF',
                  child: Text(
                    'Franc guinéen (GNF)',
                  ),
                ),

                DropdownMenuItem(
                  value: 'EUR',
                  child: Text(
                    'Euro (€)',
                  ),
                ),

                DropdownMenuItem(
                  value: 'USD',
                  child: Text(
                    'Dollar américain (\$)',
                  ),
                ),

                DropdownMenuItem(
                  value: 'AUTRE',
                  child: Text(
                    'Autre devise',
                  ),
                ),
              ],

              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _selectedCurrency = value;

                  _showCustomCurrency =
                      value == 'AUTRE';

                  if (!_showCustomCurrency) {
                    _customCurrencyController.clear();
                  }
                });
              },
            ),

            // ========================================================
            // DEVISE PERSONNALISÉE
            // ========================================================

            if (_showCustomCurrency) ...[
              const SizedBox(height: 12),

              AuthTextField(
                controller:
                    _customCurrencyController,

                label: 'Devise personnalisée',

                icon: Icons.edit_note,

                hintText:
                    'Exemple : CAD, GBP...',

                validator: _validateCurrency,
              ),
            ],

            const SizedBox(height: 20),

            // ========================================================
            // TÉLÉPHONE
            // ========================================================

            AuthTextField(
              controller: _phoneController,

              label: 'Numéro de téléphone',

              icon: Icons.phone_outlined,

              keyboardType:
                  TextInputType.phone,

              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty) {
                  return 'Veuillez entrer votre numéro de téléphone';
                }

                return null;
              },
            ),

            const SizedBox(height: 32),

            // ========================================================
            // BOUTON PRINCIPAL
            // ========================================================

            AuthGradientButton(
              label: _isEditingProfile
                  ? 'Enregistrer les modifications'
                  : 'Créer mon compte',

              isLoading: _isLoading,

              onPressed: _isEditingProfile
                  ? _updateProfile
                  : _signUp,
            ),

            // ========================================================
            // CONNEXION
            // ========================================================
            //
            // Ce bloc apparaît seulement pour un nouvel utilisateur.
            //
            // Lorsqu'on modifie le profil, on ne propose PAS de
            // créer un compte ou de se reconnecter.
            //
            // ========================================================

            if (!_isEditingProfile) ...[
              const SizedBox(height: 20),

              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const LoginScreen(),
                      ),
                    );
                  },

                  child: RichText(
                    text: const TextSpan(
                      text:
                          'Vous avez déjà un compte ? ',

                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 14,
                      ),

                      children: [
                        TextSpan(
                          text: 'Se connecter',

                          style: TextStyle(
                            color:
                                Color(0xFF3B82F6),
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
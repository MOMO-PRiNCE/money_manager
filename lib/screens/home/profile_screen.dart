import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'about_screen.dart';
import 'export_screen.dart';
import '../auth/register_screen.dart';
import '../auth/reset_password_screen.dart';
import '../auth/login_screen.dart';
import 'package:money_manager/main.dart';

class ProfileScreen extends StatefulWidget {
  final ValueChanged<bool>? onThemeChanged;
  final VoidCallback? onLanguageChanged;

  const ProfileScreen({
    super.key,
    this.onThemeChanged,
    this.onLanguageChanged,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase = Supabase.instance.client;

  // ============================================================
  // PROFIL
  // ============================================================

  Map<String, dynamic>? _profile;

  bool _isLoading = true;

  // ============================================================
  // PREFERENCES
  // ============================================================

  bool _darkMode = false;
  String _language = 'Français';

  // ============================================================
  // COULEURS
  // ============================================================

  static const Color _blue = Color(0xFF3B82F6);
  static const Color _blueDark = Color(0xFF2563EB);

  static const Color _lightBackground = Color(0xFFF8FAFC);
  static const Color _darkBackground = Color(0xFF0F172A);

  static const Color _lightCard = Colors.white;
  static const Color _darkCard = Color(0xFF1E293B);

  static const Color _lightText = Color(0xFF0F172A);
  static const Color _darkText = Colors.white;

  static const Color _lightSecondary = Color(0xFF64748B);
  static const Color _darkSecondary = Color(0xFFCBD5E1);

  static const Color _lightBorder = Color(0xFFE2E8F0);
  static const Color _darkBorder = Color(0xFF334155);

  // ============================================================
  // COULEURS DYNAMIQUES
  // ============================================================

  Color get _backgroundColor {
    return _darkMode ? _darkBackground : _lightBackground;
  }

  Color get _cardColor {
    return _darkMode ? _darkCard : _lightCard;
  }

  Color get _textColor {
    return _darkMode ? _darkText : _lightText;
  }

  Color get _secondaryTextColor {
    return _darkMode ? _darkSecondary : _lightSecondary;
  }

  Color get _borderColor {
    return _darkMode ? _darkBorder : _lightBorder;
  }

  // ============================================================
  // INITIALISATION
  // ============================================================

  @override
  void initState() {
    super.initState();
    _initialiser();
  }

  Future<void> _initialiser() async {
    await _chargerPreferences();
    await _chargerProfil();
  }

  // ============================================================
  // CHARGER LES PREFERENCES
  // ============================================================

  Future<void> _chargerPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (!mounted) return;

      setState(() {
        _darkMode = prefs.getBool('dark_mode') ?? false;
        _language = prefs.getString('language') ?? 'Français';
      });
    } catch (error) {
      debugPrint('Erreur préférences : $error');
    }
  }

  // ============================================================
  // CHARGER LE PROFIL
  // ============================================================

  Future<void> _chargerProfil() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      return;
    }

    try {
      final response = await _supabase
          .from('profiles')
          .select(
            'id, full_name, phone, currency, created_at',
          )
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        _profile = response;
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Erreur chargement profil : $error');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _afficherMessage(
        'Impossible de charger votre profil.',
        false,
      );
    }
  }

  // ============================================================
  // NOM COMPLET
  // ============================================================

  String get _fullName {
    final value = _profile?['full_name']?.toString().trim();

    if (value == null || value.isEmpty) {
      return 'Utilisateur';
    }

    return value;
  }

  // ============================================================
  // EMAIL
  // ============================================================

  String get _email {
    return _supabase.auth.currentUser?.email ?? 'Email inconnu';
  }

  // ============================================================
  // TELEPHONE
  // ============================================================

  String get _phone {
    final value = _profile?['phone']?.toString().trim();

    if (value == null || value.isEmpty) {
      return 'Non renseigné';
    }

    return value;
  }

  // ============================================================
  // INITIALES
  // ============================================================

  String get _initiales {
    final nom = _fullName.trim();

    if (nom.isEmpty || nom == 'Utilisateur') {
      return 'U';
    }

    final mots = nom.split(RegExp(r'\s+'));

    if (mots.length == 1) {
      final mot = mots.first;

      if (mot.length >= 2) {
        return mot.substring(0, 2).toUpperCase();
      }

      return mot.toUpperCase();
    }

    return '${mots.first[0]}${mots.last[0]}'.toUpperCase();
  }

  // ============================================================
  // MODE SOMBRE
  // ============================================================

  Future<void> _changerModeSombre(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setBool(
        'dark_mode',
        value,
      );

      if (!mounted) return;

      setState(() {
        _darkMode = value;
      });

      widget.onThemeChanged?.call(value);
    } catch (error) {
      debugPrint('Erreur mode sombre : $error');

      _afficherMessage(
        'Impossible de modifier le mode sombre.',
        false,
      );
    }
  }

  // ============================================================
  // LANGUE
  // ============================================================

  Future<void> _changerLangue(String langue) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(
        'language',
        langue,
      );

      if (!mounted) return;

      setState(() {
        _language = langue;
      });

      widget.onLanguageChanged?.call();

      _afficherMessage(
        langue == 'Français'
            ? 'Français sélectionné.'
            : 'English selected.',
        true,
      );
    } catch (error) {
      debugPrint('Erreur langue : $error');

      _afficherMessage(
        'Impossible de modifier la langue.',
        false,
      );
    }
  }

  // ============================================================
  // OUVRIR CHOIX LANGUE
  // ============================================================

  void _ouvrirChoixLangue() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (popupContext) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Choisir la langue',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _textColor,
                ),
              ),

              const SizedBox(height: 20),

              _buildLanguageOption(
                popupContext,
                '🇫🇷',
                'Français',
              ),

              _buildLanguageOption(
                popupContext,
                '🇬🇧',
                'English',
              ),

              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // OPTION LANGUE
  // ============================================================

  Widget _buildLanguageOption(
    BuildContext popupContext,
    String flag,
    String language,
  ) {
    final selected = _language == language;

    return ListTile(
      leading: Text(
        flag,
        style: const TextStyle(
          fontSize: 24,
        ),
      ),
      title: Text(
        language,
        style: TextStyle(
          color: _textColor,
          fontWeight:
              selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: selected
          ? const Icon(
              Icons.check_circle,
              color: _blue,
            )
          : null,
      onTap: () {
        Navigator.pop(popupContext);
        _changerLangue(language);
      },
    );
  }

  // ============================================================
  // MODIFIER LE PROFIL
  // ============================================================
  //
  // IMPORTANT :
  // On n'utilise PLUS EditProfileScreen.
  //
  // L'utilisateur est envoyé vers RegisterScreen.
  //
  // RegisterScreen doit détecter qu'un utilisateur est déjà
  // connecté et faire un UPDATE du profil au lieu d'un signUp().
  //
  // ============================================================

  Future<void> _ouvrirModifierProfil() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const RegisterScreen(),
      ),
    );

    // Quand l'utilisateur revient du RegisterScreen,
    // on recharge les informations du profil.
    if (!mounted) return;

    await _chargerProfil();
  }

  // ============================================================
  // CHANGER LE MOT DE PASSE
  // ============================================================
  //
  // On n'utilise PLUS ChangePasswordScreen.
  //
  // L'utilisateur est envoyé directement vers ResetPasswordScreen.
  //
  // ============================================================

  Future<void> _ouvrirChangerMotDePasse() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ResetPasswordScreen(),
      ),
    );
  }

  // ============================================================
  // EXPORT
  // ============================================================

  Future<void> _ouvrirExport() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ExportScreen(),
      ),
    );
  }

  // ============================================================
  // A PROPOS
  // ============================================================

  Future<void> _ouvrirAPropos() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AboutScreen(),
      ),
    );
  }

  // DECONNEXION

  Future<void> _deconnexion() async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Déconnexion'),
          content: const Text(
            'Êtes-vous sûr de vouloir vous déconnecter ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Se déconnecter'),
            ),
          ],
        );
      },
    );

    // L'utilisateur a choisi "Annuler"
    if (confirmation != true) {
      return;
    }

    try {
      // Déconnexion Supabase
      await _supabase.auth.signOut();

      if (!mounted) return;

      // Aller vers l'écran de connexion
      // et supprimer les anciennes pages
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (error) {
      debugPrint('Erreur déconnexion : $error');

      if (!mounted) return;

      _afficherMessage(
        'Erreur lors de la déconnexion.',
        false,
      );
    }
  }
  // ============================================================
  // MESSAGE
  // ============================================================

  void _afficherMessage(
    String message,
    bool success,
  ) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success
            ? const Color(0xFF10B981)
            : const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // ITEM PROFIL
  // ============================================================

  Widget _buildProfileItem({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: _cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _borderColor,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _blue.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 18,
                color: _blue,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _textColor,
                    ),
                  ),

                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: _secondaryTextColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            trailing ??
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: _secondaryTextColor,
                ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TITRE SECTION
  // ============================================================

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 4,
        bottom: 8,
      ),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.6,
          color: _secondaryTextColor,
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: _backgroundColor,
        body: Center(
          child: CircularProgressIndicator(
            color: _blue,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: Center(
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(
              maxWidth: 460,
            ),
            color: _backgroundColor,
            child: Column(
              children: [
                // ======================================================
                // HEADER
                // ======================================================

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    8,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Profil',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _textColor,
                      ),
                    ),
                  ),
                ),

                // ======================================================
                // CONTENU
                // ======================================================

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      24,
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        // ==================================================
                        // CARTE UTILISATEUR
                        // ==================================================

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _blue,
                                _blueDark,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.all(
                              Radius.circular(16),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(
                                    alpha: 0.18,
                                  ),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color:
                                        Colors.white.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  _initiales,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              const SizedBox(width: 14),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _fullName,
                                      maxLines: 1,
                                      overflow:
                                          TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight:
                                            FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),

                                    const SizedBox(height: 3),

                                    Text(
                                      _email,
                                      maxLines: 1,
                                      overflow:
                                          TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                      ),
                                    ),

                                    if (_phone !=
                                        'Non renseigné') ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        _phone,
                                        maxLines: 1,
                                        overflow:
                                            TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // ==================================================
                        // COMPTE
                        // ==================================================

                        _buildSectionTitle('Compte'),

                        _buildProfileItem(
                          icon: Icons.edit_outlined,
                          title: 'Modifier le profil',
                          subtitle:
                              'Nom, téléphone et devise',
                          onTap: _ouvrirModifierProfil,
                        ),

                        const SizedBox(height: 8),

                        _buildProfileItem(
                          icon: Icons.lock_outline,
                          title: 'Changer le mot de passe',
                          subtitle:
                              'Modifier votre mot de passe',
                          onTap: _ouvrirChangerMotDePasse,
                        ),

                        const SizedBox(height: 18),

                        // ==================================================
                        // PREFERENCES
                        // ==================================================

                        _buildSectionTitle('Préférences'),

                        _buildProfileItem(
                          icon: Icons.dark_mode_outlined,
                          title: 'Mode sombre',
                          subtitle: _darkMode
                              ? 'Activé'
                              : 'Désactivé',
                          trailing: Switch(
                            value: _darkMode,
                            activeColor: _blue,
                            onChanged: _changerModeSombre,
                          ),
                        ),

                        const SizedBox(height: 8),

                        _buildProfileItem(
                          icon: Icons.language_outlined,
                          title: 'Langue',
                          subtitle: _language,
                          onTap: _ouvrirChoixLangue,
                        ),

                        const SizedBox(height: 18),

                        // ==================================================
                        // DONNEES
                        // ==================================================

                        _buildSectionTitle('Données'),

                        _buildProfileItem(
                          icon: Icons.download_outlined,
                          title: 'Exporter les données',
                          subtitle: 'PDF, Word ou PNG',
                          onTap: _ouvrirExport,
                        ),

                        const SizedBox(height: 18),

                        // ==================================================
                        // A PROPOS
                        // ==================================================

                        _buildSectionTitle('À propos'),

                        _buildProfileItem(
                          icon: Icons.info_outline,
                          title:
                              "À propos de l'application",
                          subtitle:
                              'MoneyManager • Version 1.0.0',
                          onTap: _ouvrirAPropos,
                        ),

                        const SizedBox(height: 20),

                        // ==================================================
                        // DECONNEXION
                        // ==================================================

                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _deconnexion,
                            icon: const Icon(
                              Icons.logout_outlined,
                              color: Color(0xFFEF4444),
                            ),
                            label: const Text(
                              'Se déconnecter',
                              style: TextStyle(
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: Color(0xFFFECACA),
                              ),
                              backgroundColor:
                                  const Color(0xFFFEF2F2),
                              padding:
                                  const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
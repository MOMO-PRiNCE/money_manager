import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const Color bleu = Color(0xFF3B82F6);
  static const Color bleuFonce = Color(0xFF1D4ED8);
  static const Color fond = Color(0xFFF8FAFC);
  static const Color texte = Color(0xFF0F172A);
  static const Color texteSecondaire = Color(0xFF64748B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // ============================================================
      // FOND EXTÉRIEUR
      // ============================================================
      backgroundColor: const Color(0xFF1E293B),

      body: SafeArea(
        child: Center(
          child: Container(
            // ======================================================
            // LARGEUR DE L'APPLICATION
            // ======================================================
            constraints: const BoxConstraints(
              maxWidth: 420,
            ),

            width: double.infinity,

            color: fond,

            child: Scaffold(
              backgroundColor: Colors.transparent,

              // ====================================================
              // APP BAR
              // ====================================================
              appBar: AppBar(
                backgroundColor: fond,
                elevation: 0,
                centerTitle: true,

                leading: IconButton(
                  icon: const Icon(
                    Icons.arrow_back,
                    color: texte,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),

                title: const Text(
                  'À propos',
                  style: TextStyle(
                    color: texte,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              // ====================================================
              // CONTENU
              // ====================================================
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    10,
                    20,
                    30,
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [

                      // ==================================================
                      // LOGO
                      // ==================================================
                      Container(
                        width: 90,
                        height: 90,

                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              bleu,
                              bleuFonce,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),

                          borderRadius:
                              BorderRadius.circular(24),

                          boxShadow: [
                            BoxShadow(
                              color: bleu.withOpacity(0.25),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),

                        child: const Icon(
                          Icons
                              .account_balance_wallet_rounded,
                          color: Colors.white,
                          size: 45,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // ==================================================
                      // NOM APPLICATION
                      // ==================================================
                      const Text(
                        'MoneyManager',
                        style: TextStyle(
                          color: texte,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 6),

                      const Text(
                        'Gérez votre argent simplement',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: texteSecondaire,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 10),

                      // ==================================================
                      // VERSION
                      // ==================================================
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),

                        decoration: BoxDecoration(
                          color: bleu.withOpacity(0.10),
                          borderRadius:
                              BorderRadius.circular(20),
                        ),

                        child: const Text(
                          'Version 1.0.0',
                          style: TextStyle(
                            color: bleu,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),

                      // ==================================================
                      // PRÉSENTATION
                      // ==================================================
                      _buildSection(
                        title: 'À propos de MoneyManager',
                        icon: Icons.info_outline,
                        child: const Text(
                          'MoneyManager est une application de gestion '
                          'financière personnelle qui vous permet de suivre '
                          'vos revenus, vos dépenses, votre solde et vos budgets '
                          'depuis une seule interface.',
                          style: TextStyle(
                            color: texteSecondaire,
                            fontSize: 14,
                            height: 1.6,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // ==================================================
                      // FONCTIONNALITÉS
                      // ==================================================
                      _buildSection(
                        title: 'Fonctionnalités',
                        icon: Icons.star_outline,
                        child: Column(
                          children: [
                            _buildFeature(
                              Icons.swap_vert_rounded,
                              'Gestion des transactions',
                              'Ajoutez et consultez vos revenus et dépenses.',
                            ),

                            _buildFeature(
                              Icons
                                  .account_balance_wallet_outlined,
                              'Gestion du budget',
                              'Suivez vos dépenses par rapport à vos budgets.',
                            ),

                            _buildFeature(
                              Icons.bar_chart_rounded,
                              'Statistiques',
                              'Visualisez l’évolution de vos finances.',
                            ),

                            _buildFeature(
                              Icons.picture_as_pdf_outlined,
                              'Export des données',
                              'Exportez vos données dans différents formats.',
                            ),

                            _buildFeature(
                              Icons.person_outline,
                              'Profil utilisateur',
                              'Gérez vos informations et préférences.',
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // ==================================================
                      // DONNÉES
                      // ==================================================
                      _buildSection(
                        title: 'Vos données',
                        icon: Icons.security_outlined,
                        child: const Text(
                          'Vos informations financières sont associées à votre '
                          'compte utilisateur. L’application utilise une base '
                          'de données sécurisée pour enregistrer vos informations.',
                          style: TextStyle(
                            color: texteSecondaire,
                            fontSize: 14,
                            height: 1.6,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // ==================================================
                      // TECHNOLOGIES
                      // ==================================================
                      _buildSection(
                        title: 'Technologies',
                        icon: Icons.code_rounded,
                        child: Column(
                          children: [
                            _buildTechnology(
                              Icons.flutter_dash,
                              'Flutter',
                              'Interface de l’application',
                            ),

                            _buildTechnology(
                              Icons.storage_rounded,
                              'Supabase',
                              'Authentification et base de données',
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 30),

                      // ==================================================
                      // FOOTER
                      // ==================================================
                      const Divider(
                        color: Colors.black12,
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        'MoneyManager',
                        style: TextStyle(
                          color: texte,
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 5),

                      const Text(
                        'Votre argent. Votre contrôle.',
                        style: TextStyle(
                          color: texteSecondaire,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        '© 2026 MoneyManager',
                        style: TextStyle(
                          color: Colors.black38,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ================================================================
  // SECTION
  // ================================================================

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(18),

        border: Border.all(
          color: Colors.black.withOpacity(0.06),
        ),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,

                decoration: BoxDecoration(
                  color: bleu.withOpacity(0.10),
                  borderRadius:
                      BorderRadius.circular(10),
                ),

                child: Icon(
                  icon,
                  color: bleu,
                  size: 20,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: texte,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          child,
        ],
      ),
    );
  }

  // ================================================================
  // FONCTIONNALITÉ
  // ================================================================

  Widget _buildFeature(
    IconData icon,
    String title,
    String description,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 14,
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Container(
            width: 38,
            height: 38,

            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius:
                  BorderRadius.circular(10),
            ),

            child: Icon(
              icon,
              color: bleu,
              size: 20,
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
                  style: const TextStyle(
                    color: texte,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  description,
                  style: const TextStyle(
                    color: texteSecondaire,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================================================================
  // TECHNOLOGIE
  // ================================================================

  Widget _buildTechnology(
    IconData icon,
    String title,
    String description,
  ) {
    return Container(
      margin: const EdgeInsets.only(
        bottom: 10,
      ),

      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius:
            BorderRadius.circular(12),
      ),

      child: Row(
        children: [
          Icon(
            icon,
            color: bleu,
            size: 22,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: texte,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  description,
                  style: const TextStyle(
                    color: texteSecondaire,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
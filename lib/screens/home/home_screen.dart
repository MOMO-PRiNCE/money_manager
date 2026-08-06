import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import '../auth/login_screen.dart';
import 'transaction_screen.dart'; 

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0; 
  final SupabaseClient _supabase = Supabase.instance.client;
  late final List<Widget> _pages = [
    _buildContenuAccueilPrincipal(), 
    const TransactionScreen(),     
  ];

  // Requête : Récupère les transactions de l'utilisateur avec jointure de sa catégorie
  Future<List<Map<String, dynamic>>> _getTransactionsAvecCategories() async {
    final userId = _supabase.auth.currentUser?.id;
    final response = await _supabase
        .from('transactions')
        .select('*, categories(*)') 
        .eq('user_id', userId ?? '')
        .order('date', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  // Requête : Récupère les enveloppes budgétaires définies par l'utilisateur
  Future<List<Map<String, dynamic>>> _getBudgets() async {
    final userId = _supabase.auth.currentUser?.id;
    final response = await _supabase
        .from('budgets')
        .select()
        .eq('user_id', userId ?? '');
    return List<Map<String, dynamic>>.from(response);
  }

  // Traduit le texte d'icône stocké en BDD en un composant graphique Flutter
  IconData _getIconFromString(String? iconName) {
    switch (iconName?.toLowerCase().trim()) {
      case 'restaurant': case 'alimentation': return Icons.restaurant;
      case 'transport': case 'car': return Icons.directions_car;
      case 'home': case 'logement': return Icons.home;
      case 'bill': case 'facture': return Icons.receipt_long;
      case 'shopping': return Icons.shopping_bag_outlined;
      case 'movie': case 'loisirs': return Icons.local_movies_outlined;
      default: return Icons.shopping_bag_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    const bleuMaquette = Color(0xFF3B82F6);
    // Fond bleu clair pour l'arrière-plan
    const fondBleu = Color(0xFFB8D4F0);

    return Scaffold(
      backgroundColor: fondBleu,
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            color: fondBleu,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: _pages[_currentIndex],
              
              floatingActionButton: FloatingActionButton(
                onPressed: () => _afficherFormulaireAjoutCategorie(context),
                backgroundColor: bleuMaquette,
                shape: const CircleBorder(),
                child: const Icon(Icons.add, color: Colors.white, size: 28),
              ),
              floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
              
              // --- BARRE DE NAVIGATION INFÉRIEURE UNIFIÉE AVEC NOMS ---
              bottomNavigationBar: BottomAppBar(
                shape: const CircularNotchedRectangle(),
                notchMargin: 8.0,
                color: Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(Icons.home, 'Accueil', 0),
                    _buildNavItem(Icons.account_balance_wallet, 'Transactions', 1),
                    const SizedBox(width: 40),
                    _buildNavItem(Icons.bar_chart, 'Stats', 2),
                    _buildNavItem(Icons.person, 'Profil', 3),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    const bleuMaquette = Color(0xFF3B82F6);
    final isSelected = _currentIndex == index;
    
    return InkWell(
      onTap: () => setState(() => _currentIndex = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon, 
            color: isSelected ? bleuMaquette : Colors.black38,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? bleuMaquette : Colors.black38,
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // --- ONGLET INTERNE 0 : VUE COMPLÈTE DE L'ACCUEIL FINANCIER DYNAMIQUE ---
  // ===========================================================================
  Widget _buildContenuAccueilPrincipal() {
    final user = _supabase.auth.currentUser;
    final String fullName = user?.userMetadata?['full_name'] ?? user?.userMetadata?['nom_complet'] ?? 'Utilisateur';
    final String monnaie = user?.userMetadata?['currency'] ?? 'FCFA';

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _getTransactionsAvecCategories(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final transactions = snapshot.data ?? [];
        double totalRevenus = 0;
        double totalDepenses = 0;
        
        for (final t in transactions) {
          final type = t['type']?.toString().toLowerCase();
          final montant = double.tryParse(t['amount']?.toString() ?? '0') ?? 0.0;
          if (type == 'income') totalRevenus += montant;
          if (type == 'expense') totalDepenses += montant;
        }
        double soldeActuel = totalRevenus - totalDepenses;

        return RefreshIndicator(
          onRefresh: () async => setState(() {}),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- EN-TÊTE : Bonjour Utilisateur ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Bonjour 👋', style: TextStyle(fontSize: 16, color: Colors.black54)),
                          Text(fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(icon: const Icon(Icons.notifications_none_outlined), onPressed: () {}),
                          IconButton(
                            icon: const Icon(Icons.logout, color: Colors.redAccent),
                            onPressed: () async {
                              await _supabase.auth.signOut();
                              if (context.mounted) {
                                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
                              }
                            },
                          ),
                        ],
                      )
                    ],
                  ),
                  const SizedBox(height: 20),

                  // --- CARTE BLEUE DU SOLDE ---
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('SOLDE ACTUEL', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1)),
                        const SizedBox(height: 6),
                        Text('${soldeActuel.toInt()} $monnaie', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _buildSoldeInfo('Revenus', '${totalRevenus.toInt()} $monnaie', Colors.greenAccent, Icons.arrow_upward),
                            _buildSoldeInfo('Dépenses', '${totalDepenses.toInt()} $monnaie', Colors.redAccent, Icons.arrow_downward),
                          ],
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- LES 4 BOUTONS D'ACTION RAPIDE ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildActionButton('Revenu', Icons.arrow_upward, Colors.green),
                      _buildActionButton('Dépense', Icons.arrow_downward, Colors.red),
                      _buildActionButton('Budget', Icons.account_balance_wallet, Colors.orange),
                      _buildActionButton('Objectif', Icons.track_changes, Colors.purple),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // --- SECTION : BUDGET DU MOIS ---
                  _buildSectionHeader('Budget du mois'),
                  const SizedBox(height: 12),
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: _getBudgets(),
                    builder: (context, budgetSnapshot) {
                      final budgets = budgetSnapshot.data ?? [];
                      if (budgets.isEmpty) {
                        return const Text(
                          'Aucun budget défini pour le moment.', 
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        );
                      }
                      return Column(
                        children: budgets.map((b) {
                          final nom = b['name'] ?? 'Sans nom';
                          final limite = double.tryParse(b['amount']?.toString() ?? '0') ?? 0.0;
                          return _buildBudgetBar(nom, 0, limite, Colors.orange);
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // --- SECTION : OBJECTIFS D'ÉPARGNE ---
                  _buildSectionHeader("Objectifs d'épargne"),
                  const SizedBox(height: 12),
                  const Text(
                    'Aucun objectif defini pour le moment.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 24),

                  // --- SECTION : RÉPARTITION DÉPENSES (PieChart) ---
                  _buildSectionHeader('Répartition dépenses'),
                  const Text('Ce mois - par catégorie', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 12),
                  if (totalDepenses == 0)
                    const Text(
                      'Aucune dépense enregistrée ce mois-ci.', 
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    )
                  else
                    Row(
                      children: [
                        SizedBox(
                          width: 120,
                          height: 120,
                          child: PieChart(
                            PieChartData(
                              sectionsSpace: 4,
                              centerSpaceRadius: 40,
                              sections: _genererSectionsGraphique(transactions),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            children: _genererLegendeGraphique(transactions, monnaie),
                          ),
                        )
                      ],
                    ),
                  const SizedBox(height: 24),

                  // --- SECTION : TRANSACTIONS RÉCENTES ---
                  _buildSectionHeader('Transactions récentes'),
                  const SizedBox(height: 12),
                  if (transactions.isEmpty)
                    const Text(
                      'Aucune transaction récente.', 
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    )
                  else
                    Column(
                      children: transactions.take(5).map((t) {
                        final titre = t['description'] ?? 'Transaction';
                        final montant = double.tryParse(t['amount']?.toString() ?? '0') ?? 0.0;
                        final type = t['type']?.toString().toLowerCase();
                        
                        final categoryData = t['categories'] as Map<String, dynamic>?;
                        final String nomCategorie = categoryData?['name'] ?? 'Général';
                        final String textIcone = categoryData?['icon'] ?? '';
                        
                        final isRevenu = type == 'income';
                        final affichageMontant = '${isRevenu ? "+" : "-"}${montant.toInt()} $monnaie';
                        final couleurMontant = isRevenu ? Colors.green : Colors.red;
                        final icone = isRevenu ? Icons.trending_up : _getIconFromString(textIcone);

                        return _buildTransactionItem(titre, nomCategorie, affichageMontant, couleurMontant, icone);
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ===========================================================================
  // --- FORMULAIRE POPUP DE CRÉATION DE CATÉGORIE ---
  // ===========================================================================
  void _afficherFormulaireAjoutCategorie(BuildContext context) {
    final TextEditingController nomCategorieController = TextEditingController();
    final formKeyPopup = GlobalKey<FormState>();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setPopupState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                top: 24,
                left: 24,
                right: 24,
              ),
              child: Form(
                key: formKeyPopup,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Nouvelle catégorie',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Créez une catégorie personnalisée pour vos dépenses.',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    const Text('Nom de la catégorie', style: TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: nomCategorieController,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'Ex: Cadeaux, Santé...',
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.black12),
                        ),
                      ),
                      validator: (val) => val == null || val.trim().isEmpty ? 'Veuillez entrer un nom' : null,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3B82F6),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      onPressed: isSaving ? null : () async {
                        if (!formKeyPopup.currentState!.validate()) return;
                        setPopupState(() => isSaving = true);
                        try {
                          final userId = _supabase.auth.currentUser?.id;
                          await _supabase.from('categories').insert({
                            'name': nomCategorieController.text.trim(),
                            'icon': 'shopping',
                            'type': 'expense',
                            'user_id': userId,
                          });
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Catégorie ajoutée avec succès !'), backgroundColor: Colors.green),
                            );
                            setState(() {});
                          }
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Erreur lors de l\'enregistrement.'), backgroundColor: Colors.red),
                            );
                          }
                        } finally {
                          setPopupState(() => isSaving = false);
                        }
                      },
                      child: isSaving
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Enregistrer la catégorie', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ===========================================================================
  // --- MÉTHODES HELPER DE GRAPHES ET RESTRUCTURATION VISUELLE ---
  // ===========================================================================
  
  List<PieChartSectionData> _genererSectionsGraphique(List<Map<String, dynamic>> transactions) {
    final Map<String, double> categoriesMap = {};
    
    for (final t in transactions) {
      if (t['type']?.toString().toLowerCase() == 'expense') {
        final categoryData = t['categories'] as Map<String, dynamic>?;
        final String cat = categoryData?['name'] ?? 'Autre';
        final double m = double.tryParse(t['amount']?.toString() ?? '0') ?? 0.0;
        categoriesMap[cat] = (categoriesMap[cat] ?? 0.0) + m;
      }
    }
    
    final List<Color> couleurs = [
      Colors.blue,
      Colors.red,
      Colors.orange,
      Colors.indigo,
      Colors.brown,
      Colors.purple
    ];
    int index = 0;
    
    return categoriesMap.entries.map((e) {
      final Color color = couleurs[index % couleurs.length];
      index++;
      return PieChartSectionData(
        color: color,
        value: e.value,
        showTitle: false,
        radius: 18,
      );
    }).toList();
  }

  List<Widget> _genererLegendeGraphique(List<Map<String, dynamic>> transactions, String monnaie) {
    final Map<String, double> categoriesMap = {};
    
    for (final t in transactions) {
      if (t['type']?.toString().toLowerCase() == 'expense') {
        final categoryData = t['categories'] as Map<String, dynamic>?;
        final String cat = categoryData?['name'] ?? 'Autre';
        final double m = double.tryParse(t['amount']?.toString() ?? '0') ?? 0.0;
        categoriesMap[cat] = (categoriesMap[cat] ?? 0.0) + m;
      }
    }
    
    final List<Color> couleurs = [
      Colors.blue,
      Colors.red,
      Colors.orange,
      Colors.indigo,
      Colors.brown,
      Colors.purple
    ];
    int index = 0;
    
    return categoriesMap.entries.map((e) {
      final Color color = couleurs[index % couleurs.length];
      index++;
      return _buildGraphLegend(e.key, '${e.value.toInt()} $monnaie', color);
    }).toList();
  }

  Widget _buildSoldeInfo(String title, String amount, Color color, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: const BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            Text(amount, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButton(String label, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: const BorderRadius.all(Radius.circular(14)),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.black87),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
        ),
        TextButton(
          onPressed: () {},
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Voir tout',
            style: TextStyle(color: Color(0xFF3B82F6), fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildBudgetBar(String category, double current, double total, Color color) {
    double progress = total > 0 ? (current / total) : 0.0;
    if (progress > 1.0) progress = 1.0;
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text(category, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                ],
              ),
              Text(
                '${current.toInt()} / ${total.toInt()}',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(4)),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: Colors.black12,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildGraphLegend(String title, String amount, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
          Text(
            amount,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(String title, String subtitle, String amount, Color color, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black26.withOpacity(0.04),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: Colors.black54),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
          Text(
            amount,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/login_screen.dart';
import 'transaction_screen.dart';
import 'add_transaction_screen.dart';
import 'statistics_screen.dart';
import 'profile_screen.dart';
import 'budget_screen.dart';
import 'savings_goals_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  int _currentIndex = 0;

  List<Map<String, dynamic>> _transactions = [];
  List<Map<String, dynamic>> _budgets = [];

  double _totalEpargne = 0.0;
  double _totalRevenus = 0.0;
  double _totalDepenses = 0.0;

  String _nomUtilisateur = 'Utilisateur';

  bool _isLoadingHome = true;

  static const Color bleuPrincipal = Color(0xFF3B82F6);

  static const Color bleuFonce = Color(0xFF1D4ED8);

  static const Color fond = Color(0xFFF8FAFC);

  static const Color texteFonce = Color(0xFF0F172A);

  bool get _dark => Theme.of(context).brightness == Brightness.dark;

  Color get _fondColor => _dark ? const Color(0xFF0F172A) : fond;

  Color get _cardColor => _dark ? const Color(0xFF1E293B) : Colors.white;

  Color get _textColor => _dark ? Colors.white : texteFonce;

  Color get _secondaryColor =>
      _dark ? const Color(0xFFCBD5E1) : Colors.black54;

  Color get _mutedColor => _dark ? const Color(0xFF94A3B8) : Colors.grey;

  Color get _borderColor => _dark ? const Color(0xFF334155) : Colors.black12;

  @override
  void initState() {
    super.initState();

    final user = _supabase.auth.currentUser;

    _nomUtilisateur = _nomDepuisMetadata(user) ?? _nomDepuisEmail(user);

    _chargerDonneesHome();
  }

  String? _nomDepuisMetadata(User? user) {
    final meta = user?.userMetadata;

    if (meta == null) return null;

    const cles = [
      'full_name',
      'nom_complet',
      'name',
      'display_name',
      'username',
      'nom',
    ];

    for (final cle in cles) {
      final valeur = meta[cle]?.toString().trim();

      if (valeur != null && valeur.isNotEmpty) {
        return valeur;
      }
    }

    final prenom =
        (meta['first_name'] ?? meta['prenom'])?.toString().trim() ?? '';

    final nomFamille =
        (meta['last_name'] ?? meta['nom_famille'])?.toString().trim() ?? '';

    final complet = '$prenom $nomFamille'.trim();

    if (complet.isNotEmpty) {
      return complet;
    }

    return null;
  }

  String _nomDepuisEmail(User? user) {
    final email = user?.email;

    if (email == null || !email.contains('@')) {
      return 'Utilisateur';
    }

    final local = email.split('@').first.trim();

    if (local.isEmpty) {
      return 'Utilisateur';
    }

    return local[0].toUpperCase() + local.substring(1);
  }

  Future<String?> _chargerNomProfil() async {
    final user = _supabase.auth.currentUser;

    if (user == null) return null;

    try {
      final profil = await _supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (profil == null) return null;

      const cles = [
        'full_name',
        'nom_complet',
        'name',
        'display_name',
        'username',
        'nom',
      ];

      for (final cle in cles) {
        final valeur = profil[cle]?.toString().trim();

        if (valeur != null && valeur.isNotEmpty) {
          return valeur;
        }
      }
    } catch (e) {
      debugPrint(
        'Profil utilisateur indisponible : $e',
      );
    }

    return null;
  }

  Future<void> _chargerDonneesHome() async {
    if (!mounted) return;

    setState(() {
      _isLoadingHome = true;
    });

    List<Map<String, dynamic>> transactions = [];
    List<Map<String, dynamic>> budgets = [];
    double totalEpargne = 0.0;
    Map<String, double>? totaux;
    String? nomProfil;

    try {
      transactions = await _getTransactionsAvecCategories();
    } catch (e) {
      debugPrint(
        'Erreur chargement transactions Home : $e',
      );
    }

    try {
      totaux = await _getTotauxGlobaux();
    } catch (e) {
      debugPrint(
        'Erreur chargement totaux Home : $e',
      );
    }

    totaux ??= _calculerTotauxLocaux(transactions);

    try {
      budgets = await _getBudgets();
    } catch (e) {
      debugPrint(
        'Erreur chargement budgets Home : $e',
      );
    }

    try {
      totalEpargne = await _getTotalEpargneObjectifs();
    } catch (e) {
      debugPrint(
        'Erreur chargement épargne Home : $e',
      );
    }

    final user = _supabase.auth.currentUser;

    if (_nomDepuisMetadata(user) == null) {
      nomProfil = await _chargerNomProfil();
    }

    if (!mounted) return;

    setState(() {
      _transactions = transactions;
      _budgets = budgets;
      _totalEpargne = totalEpargne;
      _totalRevenus = totaux!['revenus'] ?? 0.0;
      _totalDepenses = totaux['depenses'] ?? 0.0;

      _nomUtilisateur = _nomDepuisMetadata(user) ??
          nomProfil ??
          _nomDepuisEmail(user);

      _isLoadingHome = false;
    });
  }

  bool _estRevenu(String type) {
    return type == 'revenu' || type == 'income';
  }

  bool _estDepense(String type) {
    return type == 'depense' || type == 'dépense' || type == 'expense';
  }

  Map<String, double> _calculerTotauxLocaux(
    List<Map<String, dynamic>> transactions,
  ) {
    double revenus = 0.0;
    double depenses = 0.0;

    for (final transaction in transactions) {
      final type = _getType(transaction);
      final montant = _getAmount(transaction);

      if (_estRevenu(type)) {
        revenus += montant;
      } else if (_estDepense(type)) {
        depenses += montant;
      }
    }

    return {
      'revenus': revenus,
      'depenses': depenses,
    };
  }

  Future<Map<String, double>?> _getTotauxGlobaux() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      return {
        'revenus': 0.0,
        'depenses': 0.0,
      };
    }

    double revenus = 0.0;
    double depenses = 0.0;

    const int taillePage = 1000;
    int debut = 0;

    while (true) {
      final page = await _supabase
          .from('transactions')
          .select('amount, type')
          .eq('user_id', userId)
          .order('id')
          .range(debut, debut + taillePage - 1);

      for (final item in page) {
        final montant = double.tryParse(
              item['amount']?.toString() ?? '0',
            ) ??
            0.0;

        final type = item['type']?.toString().toLowerCase().trim() ?? '';

        if (_estRevenu(type)) {
          revenus += montant;
        } else if (_estDepense(type)) {
          depenses += montant;
        }
      }

      if (page.length < taillePage) break;

      debut += taillePage;
    }

    return {
      'revenus': revenus,
      'depenses': depenses,
    };
  }

  Widget _buildCurrentPage() {
    switch (_currentIndex) {
      case 0:
        return _buildContenuAccueilPrincipal();

      case 1:
        return const TransactionScreen();

      case 2:
        return const StatisticsScreen();

      case 3:
        return const ProfileScreen();

      default:
        return _buildContenuAccueilPrincipal();
    }
  }

  Future<List<Map<String, dynamic>>> _getTransactionsAvecCategories() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      return [];
    }

    try {
      final response = await _supabase
          .from('transactions')
          .select(
            'id, amount, type, note, date, created_at',
          )
          .eq(
            'user_id',
            userId,
          )
          .order(
            'created_at',
            ascending: false,
          );

      final List<Map<String, dynamic>> transactions =
          List<Map<String, dynamic>>.from(
        response,
      );

      if (transactions.isEmpty) {
        return [];
      }

      for (final transaction in transactions) {
        transaction['categories'] = <Map<String, dynamic>>[];
      }

      try {
        final transactionIds = transactions
            .map(
              (transaction) => transaction['id'],
            )
            .where(
              (id) => id != null,
            )
            .toList();

        if (transactionIds.isEmpty) {
          return transactions;
        }

        final relations = await _supabase
            .from(
              'transaction_categories',
            )
            .select(
              'transaction_id, category_id',
            )
            .inFilter(
              'transaction_id',
              transactionIds,
            );

        final List<Map<String, dynamic>> relationList =
            List<Map<String, dynamic>>.from(
          relations,
        );

        if (relationList.isEmpty) {
          return transactions;
        }

        final categoryIds = relationList
            .map(
              (relation) => relation['category_id'],
            )
            .where(
              (id) => id != null,
            )
            .toSet()
            .toList();

        final Map<String, Map<String, dynamic>> categoriesById = {};

        if (categoryIds.isNotEmpty) {
          final categoriesResponse = await _supabase
              .from('categories')
              .select(
                'id, name, icon, type',
              )
              .inFilter(
                'id',
                categoryIds,
              );

          for (final category in categoriesResponse) {
            final map = Map<String, dynamic>.from(
              category,
            );

            final id = map['id']?.toString();

            if (id != null) {
              categoriesById[id] = map;
            }
          }
        }

        final Map<String, List<Map<String, dynamic>>>
            categoriesParTransaction = {};

        for (final relation in relationList) {
          final transactionId = relation['transaction_id']?.toString();

          final categoryId = relation['category_id']?.toString();

          if (transactionId == null || categoryId == null) {
            continue;
          }

          final category = categoriesById[categoryId];

          if (category == null) {
            continue;
          }

          categoriesParTransaction
              .putIfAbsent(
                transactionId,
                () => [],
              )
              .add(
                Map<String, dynamic>.from(
                  category,
                ),
              );
        }

        for (final transaction in transactions) {
          final transactionId = transaction['id']?.toString();

          if (transactionId == null) {
            continue;
          }

          transaction['categories'] =
              categoriesParTransaction[transactionId] ??
                  <Map<String, dynamic>>[];
        }
      } catch (e) {
        debugPrint(
          'Erreur chargement catégories Home : $e',
        );
      }

      return transactions;
    } catch (e) {
      debugPrint(
        'Erreur récupération transactions : $e',
      );

      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _getBudgets() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      return [];
    }

    try {
      final response = await _supabase
          .from('budgets')
          .select('*')
          .eq(
            'user_id',
            userId,
          )
          .order(
            'created_at',
            ascending: false,
          );

      return List<Map<String, dynamic>>.from(
        response,
      );
    } catch (e) {
      debugPrint(
        'Erreur récupération budgets : $e',
      );

      return [];
    }
  }

  Future<double> _getTotalEpargneObjectifs() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      return 0.0;
    }

    try {
      final response = await _supabase
          .from(
            'savings_goal_transactions',
          )
          .select(
            'amount, type',
          )
          .eq(
            'user_id',
            userId,
          );

      double totalEpargne = 0.0;

      for (final mouvement in response) {
        final amount = double.tryParse(
              mouvement['amount']?.toString() ?? '0',
            ) ??
            0.0;

        final type =
            mouvement['type']?.toString().toLowerCase().trim() ?? '';

        if (type == 'contribution') {
          totalEpargne += amount;
        } else if (type == 'withdrawal') {
          totalEpargne -= amount;
        }
      }

      if (totalEpargne < 0) {
        return 0.0;
      }

      return totalEpargne;
    } catch (e) {
      debugPrint(
        'Erreur récupération épargne : $e',
      );

      return 0.0;
    }
  }

  Map<String, dynamic>? _getCategorie(
    Map<String, dynamic> transaction,
  ) {
    final dynamic categories = transaction['categories'];

    if (categories is Map) {
      return Map<String, dynamic>.from(
        categories,
      );
    }

    if (categories is List && categories.isNotEmpty) {
      final premier = categories.first;

      if (premier is Map) {
        return Map<String, dynamic>.from(
          premier,
        );
      }
    }

    final categorieDirecte = transaction['categorie'];

    if (categorieDirecte is Map) {
      return Map<String, dynamic>.from(
        categorieDirecte,
      );
    }

    return null;
  }

  String _getNomCategorie(
    Map<String, dynamic> transaction,
  ) {
    final categorie = _getCategorie(
      transaction,
    );

    if (categorie != null) {
      final nom = categorie['name'] ?? categorie['nom'];

      if (nom != null && nom.toString().trim().isNotEmpty) {
        return nom.toString();
      }
    }

    final nomDirect =
        transaction['category_name'] ?? transaction['categorie_nom'];

    if (nomDirect != null && nomDirect.toString().trim().isNotEmpty) {
      return nomDirect.toString();
    }

    return 'Général';
  }

  String _getNomIcone(
    Map<String, dynamic> transaction,
  ) {
    final categorie = _getCategorie(
      transaction,
    );

    if (categorie != null) {
      final icon = categorie['icon'];

      if (icon != null) {
        return icon.toString();
      }
    }

    final iconDirect = transaction['icon'];

    return iconDirect?.toString() ?? '';
  }

  IconData _getIconFromString(
    String? iconName,
  ) {
    switch (iconName?.toLowerCase().trim()) {
      case 'restaurant':
      case 'alimentation':
      case 'food':
        return Icons.restaurant;

      case 'transport':
      case 'car':
        return Icons.directions_car;

      case 'home':
      case 'logement':
        return Icons.home;

      case 'bill':
      case 'facture':
        return Icons.receipt_long;

      case 'shopping':
      case 'shopping_bag':
        return Icons.shopping_bag_outlined;

      case 'movie':
      case 'loisirs':
        return Icons.local_movies_outlined;

      case 'sante':
      case 'health':
        return Icons.medical_services_outlined;

      case 'education':
        return Icons.school_outlined;

      case 'salaire':
      case 'salary':
        return Icons.attach_money;

      case 'assurance':
        return Icons.verified_user_outlined;

      default:
        return Icons.shopping_bag_outlined;
    }
  }

  double _getAmount(
    Map<String, dynamic> transaction,
  ) {
    final valeur = transaction['amount'] ?? transaction['montant'];

    return double.tryParse(
          valeur?.toString() ?? '0',
        ) ??
        0.0;
  }

  String _getType(
    Map<String, dynamic> transaction,
  ) {
    return transaction['type']?.toString().toLowerCase().trim() ?? '';
  }

  String _getNote(
    Map<String, dynamic> transaction,
  ) {
    final valeur = transaction['note'] ??
        transaction['notes'] ??
        transaction['description'] ??
        transaction['titre'];

    if (valeur == null) {
      return 'Transaction';
    }

    final texte = valeur.toString().trim();

    if (texte.isEmpty) {
      return 'Transaction';
    }

    return texte;
  }

  Future<void> _ouvrirEcran(Widget ecran) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ecran,
      ),
    );

    if (!mounted) {
      return;
    }

    await _chargerDonneesHome();
  }

  void _allerAOnglet(int index) {
    if (_currentIndex == index) {
      return;
    }

    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E293B),
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(
              maxWidth: 420,
            ),
            color: _fondColor,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: _buildCurrentPage(),
              floatingActionButton: FloatingActionButton(
                onPressed: () {
                  _ouvrirEcran(
                    const AddTransactionScreen(),
                  );
                },
                backgroundColor: bleuPrincipal,
                shape: const CircleBorder(),
                child: const Icon(
                  Icons.add,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              floatingActionButtonLocation:
                  FloatingActionButtonLocation.centerDocked,
              bottomNavigationBar: BottomAppBar(
                shape: const CircularNotchedRectangle(),
                notchMargin: 8,
                color: _cardColor,
                child: SizedBox(
                  height: 64,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildNavItem(
                        Icons.home,
                        'Accueil',
                        0,
                      ),
                      _buildNavItem(
                        Icons.account_balance_wallet,
                        'Transactions',
                        1,
                      ),
                      const SizedBox(
                        width: 40,
                      ),
                      _buildNavItem(
                        Icons.bar_chart,
                        'Statistiques',
                        2,
                      ),
                      _buildNavItem(
                        Icons.person,
                        'Profil',
                        3,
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

  Widget _buildContenuAccueilPrincipal() {
    final user = _supabase.auth.currentUser;

    final String monnaie = user?.userMetadata?['currency']?.toString() ?? 'XAF';

    if (_isLoadingHome) {
      return const Center(
        child: CircularProgressIndicator(
          color: bleuPrincipal,
        ),
      );
    }

    final transactions = _transactions;

    final double totalRevenus = _totalRevenus;
    final double totalDepenses = _totalDepenses;

    final double soldeActuel = totalRevenus - totalDepenses;

    return RefreshIndicator(
      color: bleuPrincipal,
      onRefresh: _chargerDonneesHome,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(
          20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bienvenue 👋',
                        style: TextStyle(
                          fontSize: 16,
                          color: _secondaryColor,
                        ),
                      ),
                      const SizedBox(
                        height: 4,
                      ),
                      Text(
                        _nomUtilisateur,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: _textColor,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.logout,
                    color: Colors.redAccent,
                  ),
                  onPressed: () async {
                    await _supabase.auth.signOut();

                    if (!context.mounted) {
                      return;
                    }

                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LoginScreen(),
                      ),
                      (route) => false,
                    );
                  },
                ),
              ],
            ),
            const SizedBox(
              height: 24,
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(
                24,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    bleuPrincipal,
                    bleuFonce,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(
                  24,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SOLDE ACTUEL',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  Text(
                    '${soldeActuel.toInt()} $monnaie',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(
                    height: 24,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSoldeInfoVertical(
                          title: 'Revenus',
                          amount: '${totalRevenus.toInt()} $monnaie',
                          color: Colors.greenAccent,
                          icon: Icons.arrow_upward,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 70,
                        color: Colors.white24,
                      ),
                      Expanded(
                        child: _buildSoldeInfoVertical(
                          title: 'Dépenses',
                          amount: '${totalDepenses.toInt()} $monnaie',
                          color: Colors.redAccent,
                          icon: Icons.arrow_downward,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(
              height: 24,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildActionButton(
                  'Revenu',
                  Icons.arrow_upward,
                  Colors.green,
                  () {
                    _ouvrirEcran(
                      const AddTransactionScreen(
                        initialType: 'income',
                      ),
                    );
                  },
                ),
                _buildActionButton(
                  'Dépense',
                  Icons.arrow_downward,
                  Colors.red,
                  () {
                    _ouvrirEcran(
                      const AddTransactionScreen(
                        initialType: 'expense',
                      ),
                    );
                  },
                ),
                _buildActionButton(
                  'Budget',
                  Icons.account_balance_wallet,
                  Colors.orange,
                  () {
                    _ouvrirEcran(
                      const BudgetScreen(),
                    );
                  },
                ),
                _buildActionButton(
                  'Objectif',
                  Icons.track_changes,
                  Colors.purple,
                  () {
                    _ouvrirEcran(
                      const SavingsGoalsScreen(),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(
              height: 32,
            ),
            _buildSectionHeader(
              'Budget du mois',
              onTap: () {
                _ouvrirEcran(
                  const BudgetScreen(),
                );
              },
            ),
            const SizedBox(
              height: 16,
            ),
            if (_budgets.isEmpty)
              Text(
'Aucun budget défini pour le moment.',
 style: TextStyle(
 color: _mutedColor,
                  fontSize: 13,
                ),
              )
            else
              Column(
                children: _budgets.map(
                  (budget) {
                    final nom = budget['nom'] ??
                        budget['categorie'] ??
                        budget['name'] ??
                        'Sans nom';

                    final limite = _getBudgetAmount(
                      budget,
                      [
                        'limite',
                        'amount',
                        'budget',
                        'montant',
                        'limit',
                      ],
                    );

                    final actuel = _getBudgetSpent(
                      budget,
                      transactions,
                    );

                    return _buildBudgetBar(
                      nom.toString(),
                      actuel,
                      limite,
                      Colors.orange,
                    );
                  },
                ).toList(),
              ),
            const SizedBox(
              height: 32,
            ),
            _buildSectionHeader(
              "Objectifs d'épargne",
              onTap: () {
                _ouvrirEcran(
                  const SavingsGoalsScreen(),
                );
              },
            ),
            const SizedBox(
              height: 16,
            ),
            _buildObjectifsResume(monnaie),
            const SizedBox(
              height: 32,
            ),
            _buildSectionHeader(
              'Répartition dépenses',
              onTap: () {
                _allerAOnglet(2);
              },
            ),
            Text(
'Par catégorie',
 style: TextStyle(
 color: _mutedColor,
                fontSize: 12,
              ),
            ),
            const SizedBox(
              height: 16,
            ),
            if (totalDepenses == 0)
              Text(
'Aucune dépense enregistrée.',
 style: TextStyle(
 color: _mutedColor,
                  fontSize: 13,
                ),
              )
            else
              Row(
                children: [
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 4,
                        centerSpaceRadius: 40,
                        sections: _genererSectionsGraphique(
                          transactions,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 20,
                  ),
                  Expanded(
                    child: Column(
                      children: _genererLegendeGraphique(
                        transactions,
                        monnaie,
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(
              height: 32,
            ),
            _buildSectionHeader(
              'Transactions récentes',
              onTap: () {
                _allerAOnglet(1);
              },
            ),
            const SizedBox(
              height: 16,
            ),
            if (transactions.isEmpty)
              Text(
'Aucune transaction récente.',
 style: TextStyle(
 color: _mutedColor,
                  fontSize: 13,
                ),
              )
            else
              Column(
                children: transactions.take(5).map(
                  (transaction) {
                    final note = _getNote(
                      transaction,
                    );

                    final montant = _getAmount(
                      transaction,
                    );

                    final type = _getType(
                      transaction,
                    );

                    final nomCategorie = _getNomCategorie(
                      transaction,
                    );

                    final iconName = _getNomIcone(
                      transaction,
                    );

                    final bool isRevenu = _estRevenu(type);

                    final affichageMontant = '${isRevenu ? '+' : '-'}'
                        '${montant.toInt()} '
                        '$monnaie';

                    final couleurMontant =
                        isRevenu ? Colors.green : Colors.red;

                    final icone = isRevenu
                        ? Icons.trending_up
                        : _getIconFromString(
                            iconName,
                          );

                    return _buildTransactionItem(
                      note,
                      nomCategorie,
                      affichageMontant,
                      couleurMontant,
                      icone,
                    );
                  },
                ).toList(),
              ),
            const SizedBox(
              height: 30,
            ),
          ],
        ),
      ),
    );
  }

  double _getBudgetSpent(
    Map<String, dynamic> budget,
    List<Map<String, dynamic>> transactions,
  ) {
    final categoryId = budget['category_id']?.toString();

    DateTime? startDate;
    DateTime? endDate;

    final startValue = budget['start_date']?.toString();

    final endValue = budget['end_date']?.toString();

    if (startValue != null && startValue.isNotEmpty) {
      startDate = DateTime.tryParse(
        startValue,
      );
    }

    if (endValue != null && endValue.isNotEmpty) {
      endDate = DateTime.tryParse(
        endValue,
      );
    }

    double total = 0.0;

    for (final transaction in transactions) {
      final type = _getType(
        transaction,
      );

      if (!_estDepense(type)) {
        continue;
      }

      final dateText = transaction['date']?.toString() ??
          transaction['created_at']?.toString();

      if (dateText != null) {
        final parsed = DateTime.tryParse(
          dateText,
        );

        if (parsed != null) {
          final day = DateTime(
            parsed.year,
            parsed.month,
            parsed.day,
          );

          if (startDate != null) {
            final start = DateTime(
              startDate.year,
              startDate.month,
              startDate.day,
            );

            if (day.isBefore(start)) {
              continue;
            }
          }

          if (endDate != null) {
            final end = DateTime(
              endDate.year,
              endDate.month,
              endDate.day,
            );

            if (day.isAfter(end)) {
              continue;
            }
          }
        }
      }

      if (categoryId == null || categoryId.isEmpty) {
        total += _getAmount(
          transaction,
        );

        continue;
      }

      final categories = transaction['categories'];

      bool matches = false;

      if (categories is List) {
        for (final category in categories) {
          if (category is Map && category['id']?.toString() == categoryId) {
            matches = true;
            break;
          }
        }
      }

      if (!matches) {
        continue;
      }

      total += _getAmount(
        transaction,
      );
    }

    return total;
  }

  double _getBudgetAmount(
    Map<String, dynamic> budget,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = budget[key];

      if (value == null) {
        continue;
      }

      final result = double.tryParse(
        value.toString(),
      );

      if (result != null) {
        return result;
      }
    }

    return 0.0;
  }

  Widget _buildObjectifsResume(String monnaie) {
    if (_totalEpargne <= 0) {
      return Text(
'Aucun objectif défini pour le moment.',
 style: TextStyle(
 color: _mutedColor,
          fontSize: 13,
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(
        16,
      ),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: _borderColor,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(
              10,
            ),
            decoration: BoxDecoration(
              color: Colors.purple.withOpacity(
                0.10,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.track_changes,
              color: Colors.purple,
            ),
          ),
          const SizedBox(
            width: 12,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total épargné dans les objectifs',
                  style: TextStyle(
                    fontSize: 12,
                    color: _mutedColor,
                  ),
                ),
                const SizedBox(
                  height: 4,
                ),
                Text(
                  '${_totalEpargne.toInt()} $monnaie',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _textColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSoldeInfoVertical({
    required String title,
    required String amount,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(
            7,
          ),
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(
              9,
            ),
          ),
          child: Icon(
            icon,
            size: 17,
            color: color,
          ),
        ),
        const SizedBox(
          height: 6,
        ),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
        const SizedBox(
          height: 2,
        ),
        Text(
          amount,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(
              14,
            ),
            decoration: BoxDecoration(
              color: color.withOpacity(
                0.12,
              ),
              borderRadius: BorderRadius.circular(
                16,
              ),
            ),
            child: Icon(
              icon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(
            height: 8,
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title, {
    VoidCallback? onTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _textColor,
          ),
        ),
        if (onTap != null)
          TextButton(
            onPressed: onTap,
            child: const Text(
              'Voir tout',
              style: TextStyle(
                color: bleuPrincipal,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBudgetBar(
    String category,
    double current,
    double total,
    Color color,
  ) {
    double progress = total > 0 ? current / total : 0;

    if (progress > 1) {
      progress = 1;
    }

    if (progress < 0) {
      progress = 0;
    }

    return Padding(
      padding: const EdgeInsets.only(
        bottom: 14,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(
                      width: 8,
                    ),
                    Expanded(
                      child: Text(
                        category,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: 8,
              ),
              Text(
                '${current.toInt()} / ${total.toInt()}',
                style: TextStyle(
                  fontSize: 12,
                  color: _mutedColor,
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 6,
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(
              4,
            ),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: _borderColor,
              valueColor: AlwaysStoppedAnimation<Color>(
                color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, double> _depensesParCategorie(
    List<Map<String, dynamic>> transactions,
  ) {
    final Map<String, double> categoriesMap = {};

    for (final transaction in transactions) {
      final type = _getType(
        transaction,
      );

      if (!_estDepense(type)) {
        continue;
      }

      final categorie = _getNomCategorie(
        transaction,
      );

      final montant = _getAmount(
        transaction,
      );

      categoriesMap[categorie] = (categoriesMap[categorie] ?? 0) + montant;
    }

    return categoriesMap;
  }

  List<PieChartSectionData> _genererSectionsGraphique(
    List<Map<String, dynamic>> transactions,
  ) {
    final categoriesMap = _depensesParCategorie(transactions);

    final List<Color> couleurs = [
      Colors.blue,
      Colors.red,
      Colors.orange,
      Colors.indigo,
      Colors.brown,
      Colors.purple,
    ];

    int index = 0;

    return categoriesMap.entries.map(
      (entry) {
        final couleur = couleurs[index % couleurs.length];

        index++;

        return PieChartSectionData(
          color: couleur,
          value: entry.value,
          showTitle: false,
          radius: 18,
        );
      },
    ).toList();
  }

  List<Widget> _genererLegendeGraphique(
    List<Map<String, dynamic>> transactions,
    String monnaie,
  ) {
    final categoriesMap = _depensesParCategorie(transactions);

    final List<Color> couleurs = [
      Colors.blue,
      Colors.red,
      Colors.orange,
      Colors.indigo,
      Colors.brown,
      Colors.purple,
    ];

    int index = 0;

    return categoriesMap.entries.map(
      (entry) {
        final couleur = couleurs[index % couleurs.length];

        index++;

        return _buildGraphLegend(
          entry.key,
          '${entry.value.toInt()} $monnaie',
          couleur,
        );
      },
    ).toList();
  }

  Widget _buildGraphLegend(
    String title,
    String amount,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 4,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(
                  width: 8,
                ),
                Flexible(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      color: _secondaryColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            width: 8,
          ),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(
    String title,
    String subtitle,
    String amount,
    Color color,
    IconData icon,
  ) {
    return Container(
      margin: const EdgeInsets.only(
        bottom: 10,
      ),
      padding: const EdgeInsets.all(
        12,
      ),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: _borderColor,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(
              10,
            ),
            decoration: BoxDecoration(
              color: Colors.blueGrey.withOpacity(
                0.08,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 20,
              color: _secondaryColor,
            ),
          ),
          const SizedBox(
            width: 14,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(
                  height: 3,
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _mutedColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(
            width: 8,
          ),
          Text(
            amount,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    String label,
    int index,
  ) {
    final bool isSelected = _currentIndex == index;

    final Color couleur = isSelected
        ? bleuPrincipal
        : (_dark ? Colors.white54 : Colors.black38);

    return GestureDetector(
      onTap: () {
        _allerAOnglet(index);
      },
      child: SizedBox(
        width: 70,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: couleur,
              size: 22,
            ),
            const SizedBox(
              height: 4,
            ),
            Text(
              label,
              style: TextStyle(
                color: couleur,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
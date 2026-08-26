import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';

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

  static const Color bleuPrincipal = Color(0xFF3B82F6);
  static const Color bleuFonce = Color(0xFF1D4ED8);
  static const Color fond = Color(0xFFF8FAFC);
  static const Color texteFonce = Color(0xFF0F172A);

  // ============================================================
  // INITIALISATION
  // ============================================================

  @override
  void initState() {
    super.initState();
  }

  // ============================================================
  // PAGES
  // ============================================================

  List<Widget> get _pages {
    return [
      _buildContenuAccueilPrincipal(),
      const TransactionScreen(),
      const StatisticsScreen(),
      const ProfileScreen(),
    ];
  }

  // ============================================================
  // RECUPERER LES TRANSACTIONS
  // ============================================================

  Future<List<Map<String, dynamic>>>
      _getTransactionsAvecCategories() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      return [];
    }

    try {
      // ----------------------------------------------------------
      // On récupère d'abord les transactions seules.
      // ----------------------------------------------------------

      final response = await _supabase
          .from('transactions')
          .select('*')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final List<Map<String, dynamic>> transactions =
          List<Map<String, dynamic>>.from(response);

      // ----------------------------------------------------------
      // Initialiser les catégories
      // ----------------------------------------------------------

      for (final transaction in transactions) {
        transaction['categories'] = null;
      }

      // ----------------------------------------------------------
      // ESSAI 1 :
      // récupérer les catégories par transaction_categories
      // ----------------------------------------------------------

      try {
        final List<dynamic> relations = await _supabase
            .from('transaction_categories')
            .select('''
              transaction_id,
              category_id,
              categories (
                id,
                name,
                icon,
                type
              )
            ''')
            .inFilter(
              'transaction_id',
              transactions
                  .map((transaction) => transaction['id'])
                  .where((id) => id != null)
                  .toList(),
            );

        // --------------------------------------------------------
        // Regrouper les catégories par transaction
        // --------------------------------------------------------

        final Map<String, List<Map<String, dynamic>>>
            categoriesParTransaction = {};

        for (final relation in relations) {
          if (relation is! Map) {
            continue;
          }

          final transactionId =
              relation['transaction_id']?.toString();

          if (transactionId == null) {
            continue;
          }

          final dynamic categoryData =
              relation['categories'];

          if (categoryData is Map) {
            final category =
                Map<String, dynamic>.from(categoryData);

            categoriesParTransaction
                .putIfAbsent(
                  transactionId,
                  () => [],
                )
                .add(category);
          } else if (categoryData is List) {
            for (final item in categoryData) {
              if (item is Map) {
                categoriesParTransaction
                    .putIfAbsent(
                      transactionId,
                      () => [],
                    )
                    .add(
                      Map<String, dynamic>.from(item),
                    );
              }
            }
          }
        }

        // --------------------------------------------------------
        // Ajouter les catégories aux transactions
        // --------------------------------------------------------

        for (final transaction in transactions) {
          final transactionId =
              transaction['id']?.toString();

          if (transactionId == null) {
            continue;
          }

          final categories =
              categoriesParTransaction[transactionId];

          if (categories != null &&
              categories.isNotEmpty) {
            transaction['categories'] = categories;
          }
        }
      } catch (e) {
        debugPrint(
          'Relation transaction_categories indisponible : $e',
        );
      }

      // ----------------------------------------------------------
      // ESSAI 2 :
      // relation directe categories
      // ----------------------------------------------------------

      for (final transaction in transactions) {
        final categoriesExistantes =
            transaction['categories'];

        if (categoriesExistantes is List &&
            categoriesExistantes.isNotEmpty) {
          continue;
        }

        final categoryId =
            transaction['category_id']?.toString();

        if (categoryId == null ||
            categoryId.isEmpty) {
          continue;
        }

        try {
          final categoryResponse = await _supabase
              .from('categories')
              .select('id, name, icon, type')
              .eq('id', categoryId)
              .maybeSingle();

          if (categoryResponse != null) {
            transaction['categories'] = [
              Map<String, dynamic>.from(
                categoryResponse,
              ),
            ];
          }
        } catch (e) {
          debugPrint(
            'Impossible de récupérer la catégorie : $e',
          );
        }
      }

      return transactions;
    } catch (e) {
      debugPrint(
        'Erreur récupération transactions : $e',
      );

      return [];
    }
  }

  // ============================================================
  // RECUPERER LES BUDGETS
  // ============================================================

  Future<List<Map<String, dynamic>>> _getBudgets() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      return [];
    }

    try {
      final response = await _supabase
          .from('budgets')
          .select('*')
          .eq('user_id', userId);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint(
        'Erreur récupération budgets : $e',
      );

      return [];
    }
  }

  // ============================================================
  // NOUVEAU :
  // RECUPERER L'EPARGNE TOTALE DES OBJECTIFS
  // ============================================================

  Future<double> _getTotalEpargneObjectifs() async {
    final userId = _supabase.auth.currentUser?.id;

    if (userId == null) {
      return 0.0;
    }

    try {
      final response = await _supabase
          .from('savings_goal_transactions')
          .select('amount, type')
          .eq('user_id', userId);

      double totalEpargne = 0.0;

      for (final mouvement in response) {
        final amount = double.tryParse(
              mouvement['amount']?.toString() ?? '0',
            ) ??
            0.0;

        final type = mouvement['type']
                ?.toString()
                .toLowerCase()
                .trim() ??
            '';

        // Argent placé dans un objectif
        if (type == 'contribution') {
          totalEpargne += amount;
        }

        // Argent retiré d'un objectif
        else if (type == 'withdrawal') {
          totalEpargne -= amount;
        }
      }

      // Sécurité
      if (totalEpargne < 0) {
        return 0.0;
      }

      return totalEpargne;
    } catch (e) {
      debugPrint(
        'Erreur récupération épargne des objectifs : $e',
      );

      return 0.0;
    }
  }

  // ============================================================
  // OBTENIR LA CATEGORIE DE MANIERE SECURISEE
  // ============================================================

  Map<String, dynamic>? _getCategorie(
    Map<String, dynamic> transaction,
  ) {
    final dynamic categories =
        transaction['categories'];

    // ----------------------------------------------------------
    // CAS 1 : categories = Map
    // ----------------------------------------------------------

    if (categories is Map) {
      return Map<String, dynamic>.from(categories);
    }

    // ----------------------------------------------------------
    // CAS 2 : categories = List
    // ----------------------------------------------------------

    if (categories is List &&
        categories.isNotEmpty) {
      final premier = categories.first;

      if (premier is Map) {
        return Map<String, dynamic>.from(premier);
      }
    }

    // ----------------------------------------------------------
    // CAS 3 : catégorie directement dans la transaction
    // ----------------------------------------------------------

    final categorieDirecte =
        transaction['categorie'];

    if (categorieDirecte is Map) {
      return Map<String, dynamic>.from(
        categorieDirecte,
      );
    }

    return null;
  }

  // ============================================================
  // NOM CATEGORIE
  // ============================================================

  String _getNomCategorie(
    Map<String, dynamic> transaction,
  ) {
    final categorie =
        _getCategorie(transaction);

    if (categorie != null) {
      final nom =
          categorie['name'] ??
          categorie['nom'];

      if (nom != null &&
          nom.toString().trim().isNotEmpty) {
        return nom.toString();
      }
    }

    final nomDirect =
        transaction['category_name'] ??
        transaction['categorie_nom'];

    if (nomDirect != null &&
        nomDirect.toString().trim().isNotEmpty) {
      return nomDirect.toString();
    }

    return 'Général';
  }

  // ============================================================
  // ICONE CATEGORIE
  // ============================================================

  String _getNomIcone(
    Map<String, dynamic> transaction,
  ) {
    final categorie =
        _getCategorie(transaction);

    if (categorie != null) {
      final icon =
          categorie['icon'];

      if (icon != null) {
        return icon.toString();
      }
    }

    final iconDirect =
        transaction['icon'];

    return iconDirect?.toString() ?? '';
  }

  // ============================================================
  // CONVERSION ICONE
  // ============================================================

  IconData _getIconFromString(
    String? iconName,
  ) {
    switch (
        iconName?.toLowerCase().trim()) {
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

  // ============================================================
  // MONTANT
  // ============================================================

  double _getAmount(
    Map<String, dynamic> transaction,
  ) {
    final valeur =
        transaction['amount'] ??
        transaction['montant'];

    return double.tryParse(
          valeur?.toString() ?? '0',
        ) ??
        0.0;
  }

  // ============================================================
  // TYPE
  // ============================================================

  String _getType(
    Map<String, dynamic> transaction,
  ) {
    return transaction['type']
            ?.toString()
            .toLowerCase()
            .trim() ??
        '';
  }

  // ============================================================
  // NOTE
  // ============================================================

  String _getNote(
    Map<String, dynamic> transaction,
  ) {
    final valeur =
        transaction['note'] ??
        transaction['notes'] ??
        transaction['description'] ??
        transaction['titre'];

    if (valeur == null) {
      return 'Transaction';
    }

    final texte =
        valeur.toString().trim();

    if (texte.isEmpty) {
      return 'Transaction';
    }

    return texte;
  }

  // ============================================================
  // DATE
  // ============================================================

  String _getDate(
    Map<String, dynamic> transaction,
  ) {
    final valeur =
        transaction['date'] ??
        transaction['created_at'];

    if (valeur == null) {
      return '';
    }

    try {
      final date =
          DateTime.parse(
        valeur.toString(),
      );

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } catch (_) {
      return valeur.toString();
    }
  }

  // ============================================================
  // BUILD PRINCIPAL
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor:
          const Color(0xFF1E293B),

      body: SafeArea(
        child: Center(
          child: Container(
            constraints:
                const BoxConstraints(
              maxWidth: 420,
            ),

            color: fond,

            child: Scaffold(
              backgroundColor:
                  Colors.transparent,

              // ==================================================
              // PAGE ACTUELLE
              // ==================================================

              body: IndexedStack(
                index: _currentIndex,
                children: [
                  _buildContenuAccueilPrincipal(),
                  const TransactionScreen(),
                  const StatisticsScreen(),
                  const ProfileScreen(),
                ],
              ),

              // ==================================================
              // BOUTON +
              // ==================================================

              floatingActionButton:
                  FloatingActionButton(
                onPressed: () async {
                  final result =
                      await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const AddTransactionScreen(),
                    ),
                  );

                  if (result == true &&
                      mounted) {
                    setState(() {});
                  }
                },

                backgroundColor:
                    bleuPrincipal,

                shape:
                    const CircleBorder(),

                child: const Icon(
                  Icons.add,
                  color: Colors.white,
                  size: 28,
                ),
              ),

              floatingActionButtonLocation:
                  FloatingActionButtonLocation
                      .centerDocked,

              // ==================================================
              // BARRE NAVIGATION
              // ==================================================

              bottomNavigationBar:
                  BottomAppBar(
                shape:
                    const CircularNotchedRectangle(),

                notchMargin: 8,

                color: Colors.white,

                child: SizedBox(
                  height: 64,

                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceAround,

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

  // ============================================================
  // PAGE ACCUEIL
  // ============================================================

  Widget _buildContenuAccueilPrincipal() {
    final user =
        _supabase.auth.currentUser;

    final String fullName =
        user?.userMetadata?['full_name']
                ?.toString() ??
            user?.userMetadata?['nom_complet']
                ?.toString() ??
            'Utilisateur';

    final String monnaie =
        user?.userMetadata?['currency']
                ?.toString() ??
            'XAF';

    return FutureBuilder<
        List<Map<String, dynamic>>>(
      future:
          _getTransactionsAvecCategories(),

      builder:
          (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child:
                CircularProgressIndicator(
              color:
                  bleuPrincipal,
            ),
          );
        }

        final transactions =
            snapshot.data ?? [];

        // ========================================================
        // CALCUL REVENUS / DEPENSES
        // ========================================================

        double totalRevenus = 0;
        double totalDepenses = 0;

        for (final transaction
            in transactions) {
          final type =
              _getType(transaction);

          final montant =
              _getAmount(transaction);

          if (type == 'revenu' ||
              type == 'income') {
            totalRevenus += montant;
          } else if (
              type == 'depense' ||
              type == 'dépense' ||
              type == 'expense') {
            totalDepenses += montant;
          }
        }

        // ========================================================
        // NOUVEAU :
        // RECUPERER L'EPARGNE DES OBJECTIFS
        // ========================================================

        return FutureBuilder<double>(
          future:
              _getTotalEpargneObjectifs(),

          builder:
              (context, epargneSnapshot) {
            if (epargneSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child:
                    CircularProgressIndicator(
                  color:
                      bleuPrincipal,
                ),
              );
            }

            final double totalEpargne =
                epargneSnapshot.data ?? 0.0;

            // ====================================================
            // SOLDE ACTUEL
            //
            // Revenus
            // - Dépenses
            // - Argent placé dans les objectifs
            // ====================================================

            final double soldeActuel =
                totalRevenus -
                    totalDepenses -
                    totalEpargne;

            return RefreshIndicator(
              color:
                  bleuPrincipal,

              onRefresh: () async {
                setState(() {});
              },

              child:
                  SingleChildScrollView(
                physics:
                    const AlwaysScrollableScrollPhysics(),

                padding:
                    const EdgeInsets.all(20),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    // ==================================================
                    // EN-TETE
                    // ==================================================

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,

                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,

                            children: [
                              const Text(
                                'Bienvenue 👋',
                                style:
                                    TextStyle(
                                  fontSize: 16,
                                  color:
                                      Colors.black54,
                                ),
                              ),

                              const SizedBox(
                                height: 4,
                              ),

                              Text(
                                fullName,
                                maxLines: 1,
                                overflow:
                                    TextOverflow.ellipsis,

                                style:
                                    const TextStyle(
                                  fontSize: 22,
                                  fontWeight:
                                      FontWeight.bold,
                                  color:
                                      texteFonce,
                                ),
                              ),
                            ],
                          ),
                        ),

                        IconButton(
                          icon:
                              const Icon(
                            Icons.logout,
                            color:
                                Colors.redAccent,
                          ),

                          onPressed:
                              () async {
                            await _supabase
                                .auth
                                .signOut();

                            if (!context
                                .mounted) {
                              return;
                            }

                            Navigator
                                .pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) =>
                                        const LoginScreen(),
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

                    // ==================================================
                    // CARTE SOLDE
                    // ==================================================

                    Container(
                      width:
                          double.infinity,

                      padding:
                          const EdgeInsets.all(
                        24,
                      ),

                      decoration:
                          BoxDecoration(
                        gradient:
                            const LinearGradient(
                          colors: [
                            bleuPrincipal,
                            bleuFonce,
                          ],

                          begin:
                              Alignment.topLeft,

                          end:
                              Alignment.bottomRight,
                        ),

                        borderRadius:
                            BorderRadius.circular(
                          24,
                        ),
                      ),

                      child:
                          Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          const Text(
                            'SOLDE ACTUEL',
                            style:
                                TextStyle(
                              color:
                                  Colors.white70,
                              fontSize: 12,
                              fontWeight:
                                  FontWeight.w600,
                              letterSpacing:
                                  1,
                            ),
                          ),

                          const SizedBox(
                            height: 8,
                          ),

                          Text(
                            '${soldeActuel.toInt()} $monnaie',

                            style:
                                const TextStyle(
                              color:
                                  Colors.white,
                              fontSize: 30,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),

                          const SizedBox(
                            height: 24,
                          ),

                          Row(
                            children: [
                              Expanded(
                                child:
                                    _buildSoldeInfoVertical(
                                  title:
                                      'Revenus',
                                  amount:
                                      '${totalRevenus.toInt()} $monnaie',
                                  color:
                                      Colors.greenAccent,
                                  icon:
                                      Icons.arrow_upward,
                                ),
                              ),

                              Container(
                                width: 1,
                                height: 70,
                                color:
                                    Colors.white24,
                              ),

                              Expanded(
                                child:
                                    _buildSoldeInfoVertical(
                                  title:
                                      'Dépenses',
                                  amount:
                                      '${totalDepenses.toInt()} $monnaie',
                                  color:
                                      Colors.redAccent,
                                  icon:
                                      Icons.arrow_downward,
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

                    // ==================================================
                    // ACTIONS RAPIDES
                    // ==================================================

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,

                      children: [
                        _buildActionButton(
                          'Revenu',
                          Icons.arrow_upward,
                          Colors.green,
                          () async {
                            final result =
                                await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) =>
                                        const AddTransactionScreen(
                                  initialType:
                                      'revenu',
                                ),
                              ),
                            );

                            if (result ==
                                    true &&
                                mounted) {
                              setState(() {});
                            }
                          },
                        ),

                        _buildActionButton(
                          'Dépense',
                          Icons.arrow_downward,
                          Colors.red,
                          () async {
                            final result =
                                await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) =>
                                        const AddTransactionScreen(
                                  initialType:
                                      'depense',
                                ),
                              ),
                            );

                            if (result ==
                                    true &&
                                mounted) {
                              setState(() {});
                            }
                          },
                        ),

                        _buildActionButton(
                          'Budget',
                          Icons.account_balance_wallet,
                          Colors.orange,
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const BudgetScreen(),
                              ),
                            );
                          },
                        ),

                        // ==================================================
                        // OBJECTIF
                        // ==================================================

                        _buildActionButton(
                          'Objectif',
                          Icons.track_changes,
                          Colors.purple,
                          () async {
                            final result =
                                await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const SavingsGoalsScreen(),
                              ),
                            );

                            // ==================================================
                            // RAFRAICHIR LE HOME SCREEN
                            // ==================================================

                            if (result == true &&
                                mounted) {
                              setState(() {});
                            }
                          },
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 32,
                    ),

                    // ==================================================
                    // BUDGET
                    // ==================================================

                    _buildSectionHeader(
                      'Budget du mois',
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    FutureBuilder<
                        List<
                            Map<String,
                                dynamic>>>(
                      future:
                          _getBudgets(),

                      builder:
                          (
                        context,
                        budgetSnapshot,
                      ) {
                        if (budgetSnapshot
                                .connectionState ==
                            ConnectionState
                                .waiting) {
                          return const Center(
                            child:
                                CircularProgressIndicator(
                              color:
                                  bleuPrincipal,
                            ),
                          );
                        }

                        final budgets =
                            budgetSnapshot
                                    .data ??
                                [];

                        if (budgets
                            .isEmpty) {
                          return const Text(
                            'Aucun budget défini pour le moment.',
                            style:
                                TextStyle(
                              color:
                                  Colors.grey,
                              fontSize:
                                  13,
                            ),
                          );
                        }

                        return Column(
                          children:
                              budgets.map(
                            (budget) {
                              final nom =
                                  budget['nom'] ??
                                      budget[
                                          'categorie'] ??
                                      budget[
                                          'name'] ??
                                      'Sans nom';

                              final limite =
                                  _getBudgetAmount(
                                budget,
                                [
                                  'limite',
                                  'amount',
                                  'budget',
                                  'montant',
                                  'limit',
                                ],
                              );

                              final actuel =
                                  _getBudgetAmount(
                                budget,
                                [
                                  'actuel',
                                  'depense',
                                  'spent',
                                  'utilise',
                                  'used',
                                ],
                              );

                              return _buildBudgetBar(
                                nom.toString(),
                                actuel,
                                limite,
                                Colors.orange,
                              );
                            },
                          ).toList(),
                        );
                      },
                    ),

                    const SizedBox(
                      height: 32,
                    ),

                    // ==================================================
                    // OBJECTIFS
                    // ==================================================

                    _buildSectionHeader(
                      "Objectifs d'épargne",
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    const Text(
                      'Aucun objectif défini pour le moment.',
                      style:
                          TextStyle(
                        color:
                            Colors.grey,
                        fontSize:
                            13,
                      ),
                    ),

                    const SizedBox(
                      height: 32,
                    ),

                    // ==================================================
                    // REPARTITION DEPENSES
                    // ==================================================

                    _buildSectionHeader(
                      'Répartition dépenses',
                    ),

                    const Text(
                      'Par catégorie',
                      style:
                          TextStyle(
                        color:
                            Colors.grey,
                        fontSize:
                            12,
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    if (totalDepenses == 0)
                      const Text(
                        'Aucune dépense enregistrée.',
                        style:
                            TextStyle(
                          color:
                              Colors.grey,
                          fontSize:
                              13,
                        ),
                      )
                    else
                      Row(
                        children: [
                          SizedBox(
                            width: 140,
                            height: 140,

                            child:
                                PieChart(
                              PieChartData(
                                sectionsSpace:
                                    4,

                                centerSpaceRadius:
                                    40,

                                sections:
                                    _genererSectionsGraphique(
                                  transactions,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(
                            width: 20,
                          ),

                          Expanded(
                            child:
                                Column(
                              children:
                                  _genererLegendeGraphique(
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

                    // ==================================================
                    // TRANSACTIONS RECENTES
                    // ==================================================

                    _buildSectionHeader(
                      'Transactions récentes',
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    if (transactions.isEmpty)
                      const Text(
                        'Aucune transaction récente.',
                        style:
                            TextStyle(
                          color:
                              Colors.grey,
                          fontSize:
                              13,
                        ),
                      )
                    else
                      Column(
                        children:
                            transactions
                                .take(5)
                                .map(
                          (transaction) {
                            final note =
                                _getNote(
                              transaction,
                            );

                            final montant =
                                _getAmount(
                              transaction,
                            );

                            final type =
                                _getType(
                              transaction,
                            );

                            final nomCategorie =
                                _getNomCategorie(
                              transaction,
                            );

                            final iconName =
                                _getNomIcone(
                              transaction,
                            );

                            final bool isRevenu =
                                type ==
                                        'revenu' ||
                                    type ==
                                        'income';

                            final affichageMontant =
                                '${isRevenu ? '+' : '-'}'
                                '${montant.toInt()} '
                                '$monnaie';

                            final couleurMontant =
                                isRevenu
                                    ? Colors.green
                                    : Colors.red;

                            final icone =
                                isRevenu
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
          },
        );
      },
    );
  }

  // ============================================================
  // MONTANT BUDGET
  // ============================================================

  double _getBudgetAmount(
    Map<String, dynamic> budget,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value =
          budget[key];

      if (value == null) {
        continue;
      }

      final result =
          double.tryParse(
        value.toString(),
      );

      if (result != null) {
        return result;
      }
    }

    return 0;
  }

  // ============================================================
  // INFORMATIONS SOLDE
  // ============================================================

  Widget _buildSoldeInfoVertical({
    required String title,
    required String amount,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      mainAxisAlignment:
          MainAxisAlignment.center,

      children: [
        Container(
          padding:
              const EdgeInsets.all(7),

          decoration:
              BoxDecoration(
            color:
                Colors.white24,

            borderRadius:
                BorderRadius.circular(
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

          style:
              const TextStyle(
            color:
                Colors.white70,
            fontSize: 11,
          ),
        ),

        const SizedBox(
          height: 2,
        ),

        Text(
          amount,

          style:
              TextStyle(
            color: color,
            fontSize: 14,
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // ACTION RAPIDE
  // ============================================================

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
            padding:
                const EdgeInsets.all(14),

            decoration:
                BoxDecoration(
              color:
                  color.withOpacity(
                0.12,
              ),

              borderRadius:
                  BorderRadius.circular(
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

            style:
                const TextStyle(
              fontSize: 12,
              fontWeight:
                  FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TITRE SECTION
  // ============================================================

  Widget _buildSectionHeader(
    String title,
  ) {
    return Row(
      mainAxisAlignment:
          MainAxisAlignment.spaceBetween,

      children: [
        Text(
          title,

          style:
              const TextStyle(
            fontSize: 18,
            fontWeight:
                FontWeight.bold,
            color:
                texteFonce,
          ),
        ),

        TextButton(
          onPressed: () {},

          child:
              const Text(
            'Voir tout',

            style:
                TextStyle(
              color:
                  bleuPrincipal,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // BARRE BUDGET
  // ============================================================

  Widget _buildBudgetBar(
    String category,
    double current,
    double total,
    Color color,
  ) {
    double progress =
        total > 0
            ? current / total
            : 0;

    if (progress > 1) {
      progress = 1;
    }

    if (progress < 0) {
      progress = 0;
    }

    return Padding(
      padding:
          const EdgeInsets.only(
        bottom: 14,
      ),

      child: Column(
        children: [
          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,

            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,

                    decoration:
                        BoxDecoration(
                      color: color,
                      shape:
                          BoxShape.circle,
                    ),
                  ),

                  const SizedBox(
                    width: 8,
                  ),

                  Flexible(
                    child:
                        Text(
                      category,

                      overflow:
                          TextOverflow.ellipsis,

                      style:
                          const TextStyle(
                        fontWeight:
                            FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),

              Text(
                '${current.toInt()} / ${total.toInt()}',

                style:
                    const TextStyle(
                  fontSize: 12,
                  color:
                      Colors.grey,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 6,
          ),

          ClipRRect(
            borderRadius:
                BorderRadius.circular(
              4,
            ),

            child:
                LinearProgressIndicator(
              value:
                  progress,

              minHeight:
                  6,

              backgroundColor:
                  Colors.black12,

              valueColor:
                  AlwaysStoppedAnimation<
                      Color>(
                color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // GRAPHIQUE
  // ============================================================

  List<PieChartSectionData>
      _genererSectionsGraphique(
    List<Map<String, dynamic>>
        transactions,
  ) {
    final Map<String, double>
        categoriesMap = {};

    for (final transaction
        in transactions) {
      final type =
          _getType(
        transaction,
      );

      if (type != 'depense' &&
          type != 'dépense' &&
          type != 'expense') {
        continue;
      }

      final categorie =
          _getNomCategorie(
        transaction,
      );

      final montant =
          _getAmount(
        transaction,
      );

      categoriesMap[categorie] =
          (categoriesMap[categorie] ??
                  0) +
              montant;
    }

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
        final Color couleur =
            couleurs[
                index %
                    couleurs.length];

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

  // ============================================================
  // LEGENDE GRAPHIQUE
  // ============================================================

  List<Widget>
      _genererLegendeGraphique(
    List<Map<String, dynamic>>
        transactions,
    String monnaie,
  ) {
    final Map<String, double>
        categoriesMap = {};

    for (final transaction
        in transactions) {
      final type =
          _getType(
        transaction,
      );

      if (type != 'depense' &&
          type != 'dépense' &&
          type != 'expense') {
        continue;
      }

      final categorie =
          _getNomCategorie(
        transaction,
      );

      final montant =
          _getAmount(
        transaction,
      );

      categoriesMap[categorie] =
          (categoriesMap[categorie] ??
                  0) +
              montant;
    }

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
        final Color couleur =
            couleurs[
                index %
                    couleurs.length];

        index++;

        return _buildGraphLegend(
          entry.key,
          '${entry.value.toInt()} $monnaie',
          couleur,
        );
      },
    ).toList();
  }

  // ============================================================
  // LEGENDE
  // ============================================================

  Widget _buildGraphLegend(
    String title,
    String amount,
    Color color,
  ) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 4,
      ),

      child: Row(
        mainAxisAlignment:
            MainAxisAlignment.spaceBetween,

        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,

                  decoration:
                      BoxDecoration(
                    color: color,
                    shape:
                        BoxShape.circle,
                  ),
                ),

                const SizedBox(
                  width: 8,
                ),

                Flexible(
                  child:
                      Text(
                    title,

                    style:
                        const TextStyle(
                      fontSize: 13,
                      color:
                          Colors.black54,
                    ),

                    overflow:
                        TextOverflow.ellipsis,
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

            style:
                const TextStyle(
              fontSize: 13,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TRANSACTION RECENTE
  // ============================================================

  Widget _buildTransactionItem(
    String title,
    String subtitle,
    String amount,
    Color color,
    IconData icon,
  ) {
    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 10,
      ),

      padding:
          const EdgeInsets.all(
        12,
      ),

      decoration:
          BoxDecoration(
        color:
            Colors.white,

        borderRadius:
            BorderRadius.circular(
          14,
        ),

        border:
            Border.all(
          color:
              Colors.black12,
        ),
      ),

      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.all(
              10,
            ),

            decoration:
                BoxDecoration(
              color:
                  Colors.blueGrey
                      .withOpacity(
                0.08,
              ),

              shape:
                  BoxShape.circle,
            ),

            child:
                Icon(
              icon,
              size: 20,
              color:
                  Colors.black54,
            ),
          ),

          const SizedBox(
            width: 14,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,

              children: [
                Text(
                  title,

                  maxLines: 1,

                  overflow:
                      TextOverflow
                          .ellipsis,

                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.bold,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(
                  height: 3,
                ),

                Text(
                  subtitle,

                  maxLines: 1,

                  overflow:
                      TextOverflow
                          .ellipsis,

                  style:
                      const TextStyle(
                    color:
                        Colors.grey,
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

            style:
                TextStyle(
              color: color,
              fontWeight:
                  FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // NAVIGATION DU BAS
  // ============================================================

  Widget _buildNavItem(
    IconData icon,
    String label,
    int index,
  ) {
    final bool isSelected =
        _currentIndex == index;

    final Color couleur =
        isSelected
            ? bleuPrincipal
            : Colors.black38;

    return GestureDetector(
      onTap: () {
        setState(() {
          _currentIndex =
              index;
        });
      },

      child: SizedBox(
        width: 70,

        child: Column(
          mainAxisSize:
              MainAxisSize.min,

          mainAxisAlignment:
              MainAxisAlignment
                  .center,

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

              style:
                  TextStyle(
                color: couleur,
                fontSize: 10,
                fontWeight:
                    isSelected
                        ? FontWeight
                            .bold
                        : FontWeight
                            .w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
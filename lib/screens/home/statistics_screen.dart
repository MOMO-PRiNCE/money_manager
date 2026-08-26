import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ============================================================
  // ETAT
  // ============================================================

  bool _isLoading = true;

  String _periode = 'Ce mois';

  List<Map<String, dynamic>> _transactions = [];

  double _revenus = 0;
  double _depenses = 0;
  double _solde = 0;

  Map<String, double> _depensesParCategorie = {};

  List<double> _revenusMensuels = [];
  List<double> _depensesMensuelles = [];

  String? _erreur;
  String? _currency = 'XAF';

  // COULEURS

  static const Color bleu = Color(0xFF3B82F6);
  static const Color bleuFonce = Color(0xFF1E1B4B);
  static const Color violet = Color(0xFF8B5CF6);
  static const Color fond = Color(0xFFF8F7FF);
  static const Color texte = Color(0xFF0F172A);
  static const Color texteSecondaire = Color(0xFF64748B);
  static const Color vert = Color(0xFF10B981);
  static const Color rouge = Color(0xFFEF4444);

  // ============================================================
  // INITIALISATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    _chargerStatistiques();
  }

  // ============================================================
  // DATE DEBUT DE LA PERIODE
  // ============================================================

  DateTime _getDateDebutPeriode(DateTime maintenant) {
    switch (_periode) {
      case '7 jours':
        return DateTime(
          maintenant.year,
          maintenant.month,
          maintenant.day,
        ).subtract(
          const Duration(days: 6),
        );

      case '3 mois':
        return DateTime(
          maintenant.year,
          maintenant.month - 2,
          1,
        );

      case 'Cette année':
        return DateTime(
          maintenant.year,
          1,
          1,
        );

      case 'Ce mois':
      default:
        return DateTime(
          maintenant.year,
          maintenant.month,
          1,
        );
    }
  }

  // ============================================================
  // CHARGEMENT DES STATISTIQUES
  // ============================================================

  Future<void> _chargerStatistiques() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _erreur = null;
    });

    try {
      // ----------------------------------------------------------
      // UTILISATEUR CONNECTE
      // ----------------------------------------------------------

      final user = _supabase.auth.currentUser;

      if (user == null) {
        throw Exception(
          'Aucun utilisateur connecté.',
        );
      }

      final userId = user.id;
      final profileResponse = await _supabase
          .from('profiles')
          .select('currency')
          .eq('id', userId)
          .maybeSingle();

      final currency = profileResponse?['currency']?.toString();

      if (currency != null && currency.isNotEmpty) {
        _currency = currency;
      }

      debugPrint('==============================================');
      debugPrint('CHARGEMENT STATISTIQUES');
      debugPrint('Utilisateur : $userId');
      debugPrint('Période : $_periode');
      debugPrint('==============================================');

      // DATES

      final maintenant = DateTime.now();

      final debutPeriode = _getDateDebutPeriode(
        maintenant,
      );

      // ----------------------------------------------------------
      // IMPORTANT :
      //
      // On utilise select('*') pour éviter les problèmes lorsque
      // la table contient "notes" au lieu de "note", ou lorsqu'une
      // colonne "date" n'existe pas.
      // ----------------------------------------------------------

      final response = await _supabase
          .from('transactions')
          .select('*')
          .eq(
            'user_id',
            userId,
          )
          .order(
            'created_at',
            ascending: true,
          );

      final List<Map<String, dynamic>> transactions =
          List<Map<String, dynamic>>.from(
        response,
      );

      debugPrint(
        'Nombre total de transactions : ${transactions.length}',
      );

      // ==========================================================
      // CHARGEMENT DES CATEGORIES
      // ==========================================================

      await _chargerCategories(
        transactions,
      );

      // ==========================================================
      // CALCUL DES STATISTIQUES
      // ==========================================================

      _calculerStatistiques(
        transactions,
        debutPeriode,
        maintenant,
      );

      if (!mounted) return;

      setState(() {
        _transactions = transactions;
        _isLoading = false;
        _erreur = null;
      });

      debugPrint(
        'Revenus : $_revenus',
      );

      debugPrint(
        'Dépenses : $_depenses',
      );

      debugPrint(
        'Solde : $_solde',
      );
    } catch (e, stackTrace) {
      debugPrint(
        '==============================================',
      );

      debugPrint(
        'ERREUR STATISTICS SCREEN',
      );

      debugPrint(
        'Erreur : $e',
      );

      debugPrint(
        'StackTrace : $stackTrace',
      );

      debugPrint(
        '==============================================',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _erreur = e.toString();
      });
    }
  }

  // ============================================================
  // CHARGER LES CATEGORIES
  // ============================================================

  Future<void> _chargerCategories(
    List<Map<String, dynamic>> transactions,
  ) async {
    if (transactions.isEmpty) {
      return;
    }

    // ----------------------------------------------------------
    // Initialisation
    // ----------------------------------------------------------

    for (final transaction in transactions) {
      transaction['categories_multiples'] = [];
    }

    // ----------------------------------------------------------
    // Récupération des category_id
    // ----------------------------------------------------------

    final categoryIds = transactions
        .map(
          (transaction) =>
              transaction['category_id']?.toString(),
        )
        .where(
          (id) =>
              id != null &&
              id.isNotEmpty,
        )
        .cast<String>()
        .toSet()
        .toList();

    if (categoryIds.isEmpty) {
      debugPrint(
        'Aucune catégorie trouvée dans les transactions.',
      );

      return;
    }

    try {
      debugPrint(
        'Nombre de catégories à charger : ${categoryIds.length}',
      );

      // ----------------------------------------------------------
      // Chargement des catégories
      // ----------------------------------------------------------

      final response = await _supabase
          .from('categories')
          .select(
            'id, name, icon, type',
          )
          .inFilter(
            'id',
            categoryIds,
          );

      final List<Map<String, dynamic>> categories =
          List<Map<String, dynamic>>.from(
        response,
      );

      // ----------------------------------------------------------
      // Map ID -> catégorie
      // ----------------------------------------------------------

      final Map<String, Map<String, dynamic>>
          categoriesMap = {};

      for (final category in categories) {
        final id = category['id']?.toString();

        if (id == null || id.isEmpty) {
          continue;
        }

        categoriesMap[id] = category;
      }

      // ----------------------------------------------------------
      // Associer chaque transaction à sa catégorie
      // ----------------------------------------------------------

      for (final transaction in transactions) {
        final categoryId =
            transaction['category_id']?.toString();

        if (categoryId == null ||
            categoryId.isEmpty) {
          continue;
        }

        final category =
            categoriesMap[categoryId];

        if (category != null) {
          transaction['categories_multiples'] = [
            category,
          ];
        }
      }

      debugPrint(
        'Catégories chargées : ${categories.length}',
      );
    } catch (e, stackTrace) {
      debugPrint(
        'Erreur lors du chargement des catégories : $e',
      );

      debugPrint(
        'StackTrace : $stackTrace',
      );

      // ----------------------------------------------------------
      // Les statistiques continuent même si les catégories
      // ne peuvent pas être chargées.
      // ----------------------------------------------------------

      for (final transaction in transactions) {
        transaction['categories_multiples'] = [];
      }
    }
  }

  // ============================================================
  // OBTENIR LA DATE D'UNE TRANSACTION
  // ============================================================

  DateTime? _getDateTransaction(
    Map<String, dynamic> transaction,
  ) {
    // ----------------------------------------------------------
    // 1. Colonne date
    // ----------------------------------------------------------

    final dateValue =
        transaction['date']?.toString();

    if (dateValue != null &&
        dateValue.isNotEmpty) {
      final date = DateTime.tryParse(
        dateValue,
      );

      if (date != null) {
        return date;
      }
    }

    // ----------------------------------------------------------
    // 2. Colonne created_at
    // ----------------------------------------------------------

    final createdAt =
        transaction['created_at']?.toString();

    if (createdAt != null &&
        createdAt.isNotEmpty) {
      final date = DateTime.tryParse(
        createdAt,
      );

      if (date != null) {
        return date;
      }
    }

    return null;
  }

  // ============================================================
  // OBTENIR LE TYPE
  // ============================================================

  String _getTypeTransaction(
    Map<String, dynamic> transaction,
  ) {
    return transaction['type']
            ?.toString()
            .toLowerCase()
            .trim() ??
        '';
  }

  // ============================================================
  // EST UN REVENU ?
  // ============================================================

  bool _estRevenu(
    String type,
  ) {
    return type == 'income' ||
        type == 'revenu' ||
        type == 'revenue';
  }

  // ============================================================
  // EST UNE DEPENSE ?
  // ============================================================

  bool _estDepense(
    String type,
  ) {
    return type == 'expense' ||
        type == 'depense' ||
        type == 'dépense';
  }

  // ============================================================
  // CALCUL DES STATISTIQUES
  // ============================================================

  void _calculerStatistiques(
    List<Map<String, dynamic>> transactions,
    DateTime dateDebutPeriode,
    DateTime maintenant,
  ) {
    double revenus = 0;
    double depenses = 0;

    final Map<String, double> categories = {};

    // ----------------------------------------------------------
    // Fin de période
    // ----------------------------------------------------------

    final finPeriode = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
      23,
      59,
      59,
      999,
    );

    // ----------------------------------------------------------
    // Parcours des transactions
    // ----------------------------------------------------------

    for (final transaction in transactions) {
      final montant = double.tryParse(
            transaction['amount']?.toString() ??
                '0',
          ) ??
          0;

      if (montant <= 0) {
        continue;
      }

      final date =
          _getDateTransaction(transaction);

      if (date == null) {
        continue;
      }

      // --------------------------------------------------------
      // La transaction doit être dans la période sélectionnée
      // --------------------------------------------------------

      if (date.isBefore(dateDebutPeriode) ||
          date.isAfter(finPeriode)) {
        continue;
      }

      final type =
          _getTypeTransaction(transaction);

      // --------------------------------------------------------
      // REVENUS
      // --------------------------------------------------------

      if (_estRevenu(type)) {
        revenus += montant;
      }

      // --------------------------------------------------------
      // DEPENSES
      // --------------------------------------------------------

      else if (_estDepense(type)) {
        depenses += montant;

        _ajouterCategories(
          transaction,
          montant,
          categories,
        );
      }
    }

    // ----------------------------------------------------------
    // Résultats
    // ----------------------------------------------------------

    _revenus = revenus;

    _depenses = depenses;

    _solde = revenus - depenses;

    _depensesParCategorie = categories;

    // ----------------------------------------------------------
    // Graphique
    // ----------------------------------------------------------

    _calculerEvolution(
      transactions,
      dateDebutPeriode,
      maintenant,
    );
  }

  // ============================================================
  // DEPENSES PAR CATEGORIES
  // ============================================================

  void _ajouterCategories(
    Map<String, dynamic> transaction,
    double montant,
    Map<String, double> categories,
  ) {
    final multiples =
        transaction['categories_multiples'];

    if (multiples is List &&
        multiples.isNotEmpty) {
      final noms = <String>[];

      for (final element in multiples) {
        if (element is! Map) {
          continue;
        }

        final nom =
            element['name']?.toString().trim();

        if (nom == null || nom.isEmpty) {
          continue;
        }

        if (!noms.contains(nom)) {
          noms.add(nom);
        }
      }

      if (noms.isNotEmpty) {
        final montantParCategorie =
            montant / noms.length;

        for (final nom in noms) {
          categories[nom] =
              (categories[nom] ?? 0) +
                  montantParCategorie;
        }

        return;
      }
    }

    // ----------------------------------------------------------
    // Si aucune catégorie
    // ----------------------------------------------------------

    categories['Autres'] =
        (categories['Autres'] ?? 0) +
            montant;
  }

  // ============================================================
  // NOMBRE DE PERIODES POUR LE GRAPHIQUE
  // ============================================================

  int _getNombrePeriodesGraphique() {
    switch (_periode) {
      case '7 jours':
        return 7;

      case 'Ce mois':
        return 1;

      case '3 mois':
        return 3;

      case 'Cette année':
        return 12;

      default:
        return 6;
    }
  }

  // ============================================================
  // EVOLUTION DES REVENUS ET DEPENSES
  // ============================================================

  void _calculerEvolution(
    List<Map<String, dynamic>> transactions,
    DateTime debutPeriode,
    DateTime maintenant,
  ) {
    // ----------------------------------------------------------
    // Pour "7 jours", on affiche 7 jours.
    // Pour "Ce mois", on affiche le mois actuel.
    // Pour "3 mois", les 3 derniers mois.
    // Pour "Cette année", les 12 mois.
    // ----------------------------------------------------------

    if (_periode == '7 jours') {
      _calculerEvolution7Jours(
        transactions,
        maintenant,
      );

      return;
    }

    final nombreMois =
        _getNombrePeriodesGraphique();

    final revenus =
        List<double>.filled(
      nombreMois,
      0,
    );

    final depenses =
        List<double>.filled(
      nombreMois,
      0,
    );

    // ----------------------------------------------------------
    // Parcours des transactions
    // ----------------------------------------------------------

    for (final transaction in transactions) {
      final date =
          _getDateTransaction(transaction);

      if (date == null) {
        continue;
      }

      final montant = double.tryParse(
            transaction['amount']?.toString() ??
                '0',
          ) ??
          0;

      if (montant <= 0) {
        continue;
      }

      final type =
          _getTypeTransaction(transaction);

      // --------------------------------------------------------
      // Différence en mois
      // --------------------------------------------------------

      final difference =
          (maintenant.year - date.year) * 12 +
              maintenant.month -
              date.month;

      int index;

      if (_periode == 'Cette année') {
        // Janvier = 0
        index = date.month - 1;

        if (date.year != maintenant.year) {
          continue;
        }
      } else {
        // Derniers N mois
        if (difference < 0 ||
            difference >= nombreMois) {
          continue;
        }

        index =
            nombreMois - 1 - difference;
      }

      if (index < 0 ||
          index >= nombreMois) {
        continue;
      }

      // --------------------------------------------------------
      // REVENUS
      // --------------------------------------------------------

      if (_estRevenu(type)) {
        revenus[index] += montant;
      }

      // --------------------------------------------------------
      // DEPENSES
      // --------------------------------------------------------

      else if (_estDepense(type)) {
        depenses[index] += montant;
      }
    }

    _revenusMensuels = revenus;
    _depensesMensuelles = depenses;
  }

  // ============================================================
  // EVOLUTION DES 7 DERNIERS JOURS
  // ============================================================

  void _calculerEvolution7Jours(
    List<Map<String, dynamic>> transactions,
    DateTime maintenant,
  ) {
    final revenus =
        List<double>.filled(7, 0);

    final depenses =
        List<double>.filled(7, 0);

    final aujourdHui = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
    );

    for (final transaction in transactions) {
      final date =
          _getDateTransaction(transaction);

      if (date == null) {
        continue;
      }

      final dateJour = DateTime(
        date.year,
        date.month,
        date.day,
      );

      final difference =
          aujourdHui
              .difference(dateJour)
              .inDays;

      if (difference < 0 ||
          difference > 6) {
        continue;
      }

      final index = 6 - difference;

      final montant = double.tryParse(
            transaction['amount']?.toString() ??
                '0',
          ) ??
          0;

      if (montant <= 0) {
        continue;
      }

      final type =
          _getTypeTransaction(transaction);

      if (_estRevenu(type)) {
        revenus[index] += montant;
      } else if (_estDepense(type)) {
        depenses[index] += montant;
      }
    }

    _revenusMensuels = revenus;
    _depensesMensuelles = depenses;
  }

  // ============================================================
  // FORMAT ARGENT
  // ============================================================

  String _formatMoney(double value) {
  final nombre = value.round().toString();

  return '${nombre.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (match) => '${match.group(1)} ',
  )} $_currency';
}

  // ============================================================
  // FORMAT DATE
  // ============================================================

  String _dateToString(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  // ============================================================
  // NOM DU MOIS
  // ============================================================

  String _nomMois(
    int index, {
    int? nombreMois,
  }) {
    final maintenant = DateTime.now();

    const mois = [
      'Jan',
      'Fév',
      'Mar',
      'Avr',
      'Mai',
      'Juin',
      'Juil',
      'Août',
      'Sep',
      'Oct',
      'Nov',
      'Déc',
    ];

    if (_periode == 'Cette année') {
      if (index >= 0 &&
          index < 12) {
        return mois[index];
      }

      return '';
    }

    final nombre =
        nombreMois ??
            _revenusMensuels.length;

    final date = DateTime(
      maintenant.year,
      maintenant.month -
          (nombre - 1 - index),
      1,
    );

    return mois[date.month - 1];
  }

  // ============================================================
  // NOM DU JOUR
  // ============================================================

  String _nomJour(int index) {
    final maintenant = DateTime.now();

    final aujourdHui = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
    );

    final date = aujourdHui.subtract(
      Duration(
        days: 6 - index,
      ),
    );

    const jours = [
      'Lun',
      'Mar',
      'Mer',
      'Jeu',
      'Ven',
      'Sam',
      'Dim',
    ];

    return jours[date.weekday - 1];
  }

  // ============================================================
  // TAUX EPARGNE
  // ============================================================

  double get _tauxEpargne {
    if (_revenus <= 0) {
      return 0;
    }

    return ((_revenus - _depenses) /
            _revenus) *
        100;
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fond,

      appBar: AppBar(
        backgroundColor: bleuFonce,
        foregroundColor: Colors.white,
        elevation: 0,

        title: const Text(
          'Statistiques',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          IconButton(
            onPressed:
                _chargerStatistiques,
            tooltip: 'Actualiser',
            icon: const Icon(
              Icons.refresh,
            ),
          ),
        ],
      ),

      body: _isLoading
          ? const Center(
              child:
                  CircularProgressIndicator(
                color: bleu,
              ),
            )
          : _erreur != null
              ? _buildErreur()
              : RefreshIndicator(
                  color: bleu,

                  onRefresh:
                      _chargerStatistiques,

                  child:
                      SingleChildScrollView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),

                    padding:
                        const EdgeInsets.all(16),

                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,

                      children: [
                        _buildPeriodeSelector(),

                        const SizedBox(
                          height: 20,
                        ),

                        _buildResume(),

                        const SizedBox(
                          height: 20,
                        ),

                        _buildEvolutionCard(),

                        const SizedBox(
                          height: 20,
                        ),

                        _buildCategoriesCard(),

                        const SizedBox(
                          height: 20,
                        ),

                        _buildRevenusDepensesCard(),

                        const SizedBox(
                          height: 20,
                        ),

                        _buildEpargneCard(),

                        const SizedBox(
                          height: 20,
                        ),

                        _buildInsightCard(),

                        const SizedBox(
                          height: 20,
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }

  // ============================================================
  // ERREUR
  // ============================================================

  Widget _buildErreur() {
    return Center(
      child: SingleChildScrollView(
        padding:
            const EdgeInsets.all(24),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [
            Container(
              width: 70,
              height: 70,

              decoration:
                  BoxDecoration(
                color:
                    rouge.withOpacity(0.10),
                shape:
                    BoxShape.circle,
              ),

              child: const Icon(
                Icons.error_outline,
                color: rouge,
                size: 38,
              ),
            ),

            const SizedBox(
              height: 18,
            ),

            const Text(
              'Impossible de charger les statistiques',
              textAlign:
                  TextAlign.center,

              style: TextStyle(
                color: texte,
                fontSize: 17,
                fontWeight:
                    FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 8,
            ),

            Text(
              _erreur ?? '',
              textAlign:
                  TextAlign.center,

              style:
                  const TextStyle(
                color:
                    texteSecondaire,
                fontSize: 12,
                height: 1.4,
              ),
            ),

            const SizedBox(
              height: 20,
            ),

            ElevatedButton.icon(
              onPressed:
                  _chargerStatistiques,

              icon: const Icon(
                Icons.refresh,
              ),

              label: const Text(
                'Réessayer',
              ),

              style:
                  ElevatedButton.styleFrom(
                backgroundColor: bleu,
                foregroundColor:
                    Colors.white,
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // FILTRE PERIODE
  // ============================================================

  Widget _buildPeriodeSelector() {
    const periodes = [
      '7 jours',
      'Ce mois',
      '3 mois',
      'Cette année',
    ];

    return SingleChildScrollView(
      scrollDirection:
          Axis.horizontal,

      child: Row(
        children:
            periodes.map(
          (periode) {
            final selected =
                _periode == periode;

            return Padding(
              padding:
                  const EdgeInsets.only(
                right: 8,
              ),

              child: ChoiceChip(
                label:
                    Text(periode),

                selected:
                    selected,

                onSelected: (_) {
                  if (_periode ==
                      periode) {
                    return;
                  }

                  setState(() {
                    _periode =
                        periode;
                  });

                  _chargerStatistiques();
                },

                selectedColor:
                    violet,

                labelStyle:
                    TextStyle(
                  color: selected
                      ? Colors.white
                      : texteSecondaire,

                  fontWeight:
                      FontWeight.w600,
                ),
              ),
            );
          },
        ).toList(),
      ),
    );
  }

  // ============================================================
  // RESUME
  // ============================================================

  Widget _buildResume() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child:
                  _buildStatCard(
                title: 'Revenus',
                value:
                    _formatMoney(
                  _revenus,
                ),
                icon:
                    Icons.arrow_downward,
                color: vert,
              ),
            ),

            const SizedBox(
              width: 12,
            ),

            Expanded(
              child:
                  _buildStatCard(
                title: 'Dépenses',
                value:
                    _formatMoney(
                  _depenses,
                ),
                icon:
                    Icons.arrow_upward,
                color: rouge,
              ),
            ),
          ],
        ),

        const SizedBox(
          height: 12,
        ),

        _buildStatCard(
          title: 'Solde',
          value:
              _formatMoney(
            _solde,
          ),
          icon:
              Icons.account_balance_wallet_outlined,
          color: bleu,
        ),
      ],
    );
  }

  // ============================================================
  // CARTE STATISTIQUE
  // ============================================================

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding:
          const EdgeInsets.all(18),

      decoration:
          BoxDecoration(
        color: Colors.white,

        borderRadius:
            BorderRadius.circular(18),

        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withOpacity(
              0.04,
            ),
            blurRadius: 12,
            offset:
                const Offset(0, 4),
          ),
        ],
      ),

      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.all(10),

            decoration:
                BoxDecoration(
              color:
                  color.withOpacity(
                0.10,
              ),

              borderRadius:
                  BorderRadius.circular(
                12,
              ),
            ),

            child: Icon(
              icon,
              color: color,
              size: 22,
            ),
          ),

          const SizedBox(
            width: 12,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  title,
                  style:
                      const TextStyle(
                    fontSize: 12,
                    color:
                        texteSecondaire,
                  ),
                ),

                const SizedBox(
                  height: 4,
                ),

                Text(
                  value,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,

                  style:
                      const TextStyle(
                    fontSize: 16,
                    fontWeight:
                        FontWeight.bold,
                    color: texte,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EVOLUTION
  // ============================================================

  Widget _buildEvolutionCard() {
    final valeurs = [
      ..._revenusMensuels,
      ..._depensesMensuelles,
    ];

    double maxValeur = 0;

    for (final valeur in valeurs) {
      if (valeur > maxValeur) {
        maxValeur = valeur;
      }
    }

    if (maxValeur <= 0) {
      maxValeur = 100;
    }

    final nombre =
        _revenusMensuels.length;

    return _buildCard(
      title:
          'Évolution du solde',

      subtitle:
          _periode == '7 jours'
              ? 'Revenus et dépenses des 7 derniers jours'
              : 'Revenus et dépenses de la période',

      child: SizedBox(
        height: 240,

        child: LineChart(
          LineChartData(
            minX: 0,

            maxX:
                (nombre - 1).toDouble(),

            minY: 0,

            maxY:
                maxValeur * 1.2,

            gridData:
                const FlGridData(
              show: true,
              drawVerticalLine:
                  false,
            ),

            borderData:
                FlBorderData(
              show: false,
            ),

            titlesData:
                FlTitlesData(
              rightTitles:
                  const AxisTitles(
                sideTitles:
                    SideTitles(
                  showTitles:
                      false,
                ),
              ),

              topTitles:
                  const AxisTitles(
                sideTitles:
                    SideTitles(
                  showTitles:
                      false,
                ),
              ),

              leftTitles:
                  const AxisTitles(
                sideTitles:
                    SideTitles(
                  showTitles: true,
                  reservedSize:
                      45,
                ),
              ),

              bottomTitles:
                  AxisTitles(
                sideTitles:
                    SideTitles(
                  showTitles: true,
                  reservedSize:
                      30,

                  getTitlesWidget:
                      (value, meta) {
                    final index =
                        value.toInt();

                    if (index < 0 ||
                        index >=
                            nombre) {
                      return const SizedBox();
                    }

                    String label;

                    if (_periode ==
                        '7 jours') {
                      label =
                          _nomJour(
                        index,
                      );
                    } else {
                      label =
                          _nomMois(
                        index,
                        nombreMois:
                            nombre,
                      );
                    }

                    return Text(
                      label,
                      style:
                          const TextStyle(
                        fontSize: 10,
                        color:
                            texteSecondaire,
                      ),
                    );
                  },
                ),
              ),
            ),

            lineBarsData: [
              // --------------------------------------------------
              // REVENUS
              // --------------------------------------------------

              LineChartBarData(
                spots:
                    List.generate(
                  nombre,
                  (index) {
                    return FlSpot(
                      index.toDouble(),
                      _revenusMensuels[
                          index],
                    );
                  },
                ),

                isCurved: true,

                barWidth: 3,

                color: vert,

                dotData:
                    const FlDotData(
                  show: false,
                ),
              ),

              // --------------------------------------------------
              // DEPENSES
              // --------------------------------------------------

              LineChartBarData(
                spots:
                    List.generate(
                  nombre,
                  (index) {
                    return FlSpot(
                      index.toDouble(),
                      _depensesMensuelles[
                          index],
                    );
                  },
                ),

                isCurved: true,

                barWidth: 3,

                color: rouge,

                dotData:
                    const FlDotData(
                  show: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // DEPENSES PAR CATEGORIE
  // ============================================================

  Widget _buildCategoriesCard() {
    if (_depensesParCategorie
        .isEmpty) {
      return _buildCard(
        title:
            'Dépenses par catégorie',

        subtitle:
            'Répartition de vos dépenses',

        child: const Padding(
          padding:
              EdgeInsets.symmetric(
            vertical: 30,
          ),

          child: Center(
            child: Text(
              'Aucune dépense enregistrée.',
              style:
                  TextStyle(
                color:
                    texteSecondaire,
              ),
            ),
          ),
        ),
      );
    }

    final categories =
        _depensesParCategorie
            .entries
            .toList()
          ..sort(
            (a, b) =>
                b.value.compareTo(
              a.value,
            ),
          );

    return _buildCard(
      title:
          'Dépenses par catégorie',

      subtitle:
          'Classement des postes',

      child: Column(
        children:
            categories.map(
          (entry) {
            final pourcentage =
                _depenses == 0
                    ? 0.0
                    : entry.value /
                        _depenses;

            final valeurProgression =
                pourcentage.clamp(
              0.0,
              1.0,
            );

            return Padding(
              padding:
                  const EdgeInsets.only(
                bottom: 16,
              ),

              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.key,
                          maxLines: 1,
                          overflow:
                              TextOverflow
                                  .ellipsis,

                          style:
                              const TextStyle(
                            fontWeight:
                                FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),

                      Text(
                        '${(pourcentage * 100).toStringAsFixed(1)} %',

                        style:
                            const TextStyle(
                          fontSize: 11,
                          color:
                              texteSecondaire,
                        ),
                      ),

                      const SizedBox(
                        width: 8,
                      ),

                      Text(
                        _formatMoney(
                          entry.value,
                        ),

                        style:
                            const TextStyle(
                          fontSize: 12,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: 7,
                  ),

                  ClipRRect(
                    borderRadius:
                        BorderRadius.circular(
                      10,
                    ),

                    child:
                        LinearProgressIndicator(
                      value:
                          valeurProgression,

                      minHeight: 7,

                      backgroundColor:
                          const Color(
                        0xFFE2E8F0,
                      ),

                      color:
                          violet,
                    ),
                  ),
                ],
              ),
            );
          },
        ).toList(),
      ),
    );
  }

  // ============================================================
  // REVENUS VS DEPENSES
  // ============================================================

  Widget _buildRevenusDepensesCard() {
    double maxValeur = 0;

    final nombre =
        _revenusMensuels.length;

    for (int i = 0;
        i < nombre;
        i++) {
      if (_revenusMensuels[i] >
          maxValeur) {
        maxValeur =
            _revenusMensuels[i];
      }

      if (_depensesMensuelles[i] >
          maxValeur) {
        maxValeur =
            _depensesMensuelles[i];
      }
    }

    if (maxValeur <= 0) {
      maxValeur = 100;
    }

    return _buildCard(
      title:
          'Revenus vs dépenses',

      subtitle:
          'Comparaison de la période',

      child: SizedBox(
        height: 250,

        child: BarChart(
          BarChartData(
            minY: 0,

            maxY:
                maxValeur * 1.2,

            borderData:
                FlBorderData(
              show: false,
            ),

            gridData:
                const FlGridData(
              show: true,
              drawVerticalLine:
                  false,
            ),

            titlesData:
                FlTitlesData(
              rightTitles:
                  const AxisTitles(
                sideTitles:
                    SideTitles(
                  showTitles:
                      false,
                ),
              ),

              topTitles:
                  const AxisTitles(
                sideTitles:
                    SideTitles(
                  showTitles:
                      false,
                ),
              ),

              leftTitles:
                  const AxisTitles(
                sideTitles:
                    SideTitles(
                  showTitles: true,
                  reservedSize:
                      45,
                ),
              ),

              bottomTitles:
                  AxisTitles(
                sideTitles:
                    SideTitles(
                  showTitles: true,
                  reservedSize:
                      30,

                  getTitlesWidget:
                      (value, meta) {
                    final index =
                        value.toInt();

                    if (index < 0 ||
                        index >=
                            nombre) {
                      return const SizedBox();
                    }

                    String label;

                    if (_periode ==
                        '7 jours') {
                      label =
                          _nomJour(
                        index,
                      );
                    } else {
                      label =
                          _nomMois(
                        index,
                        nombreMois:
                            nombre,
                      );
                    }

                    return Text(
                      label,
                      style:
                          const TextStyle(
                        fontSize: 10,
                        color:
                            texteSecondaire,
                      ),
                    );
                  },
                ),
              ),
            ),

            barGroups:
                List.generate(
              nombre,
              (index) {
                return BarChartGroupData(
                  x: index,

                  barsSpace: 4,

                  barRods: [
                    // ------------------------------------------------
                    // REVENUS
                    // ------------------------------------------------

                    BarChartRodData(
                      toY:
                          _revenusMensuels[
                              index],

                      width: 8,

                      color: vert,

                      borderRadius:
                          BorderRadius
                              .circular(
                        3,
                      ),
                    ),

                    // ------------------------------------------------
                    // DEPENSES
                    // ------------------------------------------------

                    BarChartRodData(
                      toY:
                          _depensesMensuelles[
                              index],

                      width: 8,

                      color: rouge,

                      borderRadius:
                          BorderRadius
                              .circular(
                        3,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // EPARGNE
  // ============================================================

  Widget _buildEpargneCard() {
    final taux =
        _tauxEpargne.clamp(
      0.0,
      100.0,
    );

    return _buildCard(
      title:
          'Taux d’épargne',

      subtitle:
          'Part de vos revenus conservée',

      child: Column(
        children: [
          const SizedBox(
            height: 10,
          ),

          Text(
            '${_tauxEpargne.toStringAsFixed(1)} %',

            style:
                const TextStyle(
              fontSize: 36,
              fontWeight:
                  FontWeight.bold,
              color: violet,
            ),
          ),

          const SizedBox(
            height: 12,
          ),

          ClipRRect(
            borderRadius:
                BorderRadius.circular(
              20,
            ),

            child:
                LinearProgressIndicator(
              value:
                  taux / 100,

              minHeight: 10,

              backgroundColor:
                  const Color(
                0xFFE2E8F0,
              ),

              color:
                  violet,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CONSEIL
  // ============================================================

  Widget _buildInsightCard() {
    String message;

    if (_revenus == 0 &&
        _depenses == 0) {
      message =
          'Ajoutez vos premières transactions pour obtenir des analyses personnalisées.';
    } else if (_depenses >
        _revenus) {
      message =
          'Attention : vos dépenses sont supérieures à vos revenus sur cette période.';
    } else if (_tauxEpargne >=
        20) {
      message =
          'Bonne gestion ! Vous conservez une bonne partie de vos revenus.';
    } else {
      message =
          'Vos finances sont équilibrées. Surveillez vos principales catégories de dépenses.';
    }

    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(18),

      decoration:
          BoxDecoration(
        color:
            const Color(0xFFEEE9FE),

        borderRadius:
            BorderRadius.circular(
          18,
        ),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Icon(
            Icons.lightbulb_outline,
            color: violet,
          ),

          const SizedBox(
            width: 12,
          ),

          Expanded(
            child: Text(
              message,

              style:
                  const TextStyle(
                color:
                    Color(0xFF4C1D95),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CARD GENERIQUE
  // ============================================================

  Widget _buildCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(18),

      decoration:
          BoxDecoration(
        color:
            Colors.white,

        borderRadius:
            BorderRadius.circular(
          20,
        ),

        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withOpacity(
              0.04,
            ),

            blurRadius:
                12,

            offset:
                const Offset(0, 4),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Text(
            title,

            style:
                const TextStyle(
              fontSize: 16,
              fontWeight:
                  FontWeight.bold,
              color: texte,
            ),
          ),

          const SizedBox(
            height: 4,
          ),

          Text(
            subtitle,

            style:
                const TextStyle(
              fontSize: 12,
              color:
                  texteSecondaire,
            ),
          ),

          const SizedBox(
            height: 18,
          ),

          child,
        ],
      ),
    );
  }
}
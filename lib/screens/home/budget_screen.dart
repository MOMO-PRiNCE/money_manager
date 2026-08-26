import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  // ============================================================
  // DONNÉES
  // ============================================================

  List<Map<String, dynamic>> _budgets = [];
  List<Map<String, dynamic>> _categories = [];

  // Dépenses calculées pour chaque budget
  final Map<String, double> _depensesParBudget = {};

  bool _isLoading = true;
  bool _isSaving = false;
  bool _darkMode = false;

  // ============================================================
  // COULEURS
  // ============================================================

  static const Color _blue = Color(0xFF3B82F6);
  static const Color _blueDark = Color(0xFF2563EB);

  static const Color _green = Color(0xFF10B981);
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _red = Color(0xFFEF4444);

  static const Color _pageDarkBackground = Color(0xFF1E293B);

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
  // GETTERS COULEURS
  // ============================================================

  Color get _backgroundColor =>
      _darkMode ? _darkBackground : _lightBackground;

  Color get _cardColor =>
      _darkMode ? _darkCard : _lightCard;

  Color get _textColor =>
      _darkMode ? _darkText : _lightText;

  Color get _secondaryTextColor =>
      _darkMode ? _darkSecondary : _lightSecondary;

  Color get _borderColor =>
      _darkMode ? _darkBorder : _lightBorder;

  Color get _inputColor =>
      _darkMode
          ? const Color(0xFF0F172A)
          : const Color(0xFFF8FAFC);

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _initialiser();
  }

  Future<void> _initialiser() async {
    await _chargerPreferences();
    await _chargerCategories();
    await _chargerBudgets();
  }

  // ============================================================
  // PRÉFÉRENCES
  // ============================================================

  Future<void> _chargerPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (!mounted) return;

      setState(() {
        _darkMode = prefs.getBool('dark_mode') ?? false;
      });
    } catch (error) {
      debugPrint(
        'Erreur chargement préférences : $error',
      );
    }
  }

  // ============================================================
  // CHARGER CATÉGORIES
  // ============================================================

  Future<void> _chargerCategories() async {
    final user = _supabase.auth.currentUser;

    if (user == null) return;

    try {
      final response = await _supabase
          .from('categories')
          .select('id, name, icon, type')
          .eq('user_id', user.id)
          .eq('type', 'expense')
          .order('name');

      if (!mounted) return;

      setState(() {
        _categories =
            List<Map<String, dynamic>>.from(response);
      });
    } catch (error) {
      debugPrint(
        'Erreur chargement catégories : $error',
      );
    }
  }

  // ============================================================
  // CHARGER BUDGETS
  // ============================================================

  Future<void> _chargerBudgets() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _afficherMessage(
        'Utilisateur non connecté.',
        false,
      );

      return;
    }

    try {
      final response = await _supabase
          .from('budgets')
          .select(
            'id, user_id, name, amount, period, '
            'start_date, end_date, category_id, created_at',
          )
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      final budgets =
          List<Map<String, dynamic>>.from(response);

      final Map<String, double> depenses = {};

      // ========================================================
      // CALCUL DES DÉPENSES DE CHAQUE BUDGET
      // ========================================================

      for (final budget in budgets) {
        final budgetId =
            budget['id']?.toString();

        if (budgetId == null) continue;

        final startDate =
            _parseDate(budget['start_date']);

        final endDate =
            _parseDate(budget['end_date']);

        if (startDate == null || endDate == null) {
          depenses[budgetId] = 0;
          continue;
        }

        var query = _supabase
            .from('transactions')
            .select(
              'amount, type, date, category_id',
            )
            .eq('user_id', user.id)
            .eq('type', 'expense')
            .gte(
              'date',
              _formatDateForSupabase(startDate),
            )
            .lte(
              'date',
              _formatDateForSupabase(endDate),
            );

        // ======================================================
        // SI BUDGET PAR CATÉGORIE
        // ======================================================

        final categoryId =
            budget['category_id']?.toString();

        if (categoryId != null &&
            categoryId.isNotEmpty) {
          query = query.eq(
            'category_id',
            categoryId,
          );
        }

        // ======================================================
        // SI category_id == NULL
        // C'EST UN BUDGET GLOBAL
        // DONC ON NE FILTRE PAS PAR CATÉGORIE
        // ======================================================

        final transactions = await query;

        double totalDepense = 0;

        for (final transaction in transactions) {
          final amount =
              double.tryParse(
                    transaction['amount']
                            ?.toString() ??
                        '',
                  ) ??
                  0;

          totalDepense += amount;
        }

        depenses[budgetId] = totalDepense;
      }

      if (!mounted) return;

      setState(() {
        _budgets = budgets;

        _depensesParBudget
          ..clear()
          ..addAll(depenses);

        _isLoading = false;
      });
    } catch (error) {
      debugPrint(
        'Erreur chargement budgets : $error',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _afficherMessage(
        'Impossible de charger les budgets.',
        false,
      );
    }
  }

  // ============================================================
  // CRÉER BUDGET
  // ============================================================

  Future<void> _creerBudget({
    required String name,
    required double amount,
    required String period,
    required DateTime startDate,
    required DateTime endDate,
    String? categoryId,
  }) async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      _afficherMessage(
        'Utilisateur non connecté.',
        false,
      );
      return;
    }

    try {
      setState(() {
        _isSaving = true;
      });

      await _supabase.from('budgets').insert({
        'user_id': user.id,
        'name': name,
        'amount': amount,
        'period': period,
        'start_date':
            _formatDateForSupabase(startDate),
        'end_date':
            _formatDateForSupabase(endDate),

        // NULL = budget global
        'category_id': categoryId,
      });

      if (!mounted) return;

      Navigator.pop(context);

      _afficherMessage(
        'Budget créé avec succès.',
        true,
      );

      await _chargerBudgets();
    } catch (error) {
      debugPrint(
        'Erreur création budget : $error',
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _afficherMessage(
        'Impossible de créer le budget.',
        false,
      );
    }
  }

  // ============================================================
  // MODIFIER BUDGET
  // ============================================================

  Future<void> _modifierBudget({
    required String id,
    required String name,
    required double amount,
    required String period,
    required DateTime startDate,
    required DateTime endDate,
    String? categoryId,
  }) async {
    try {
      setState(() {
        _isSaving = true;
      });

      await _supabase
          .from('budgets')
          .update({
        'name': name,
        'amount': amount,
        'period': period,
        'start_date':
            _formatDateForSupabase(startDate),
        'end_date':
            _formatDateForSupabase(endDate),
        'category_id': categoryId,
      }).eq('id', id);

      if (!mounted) return;

      Navigator.pop(context);

      _afficherMessage(
        'Budget modifié avec succès.',
        true,
      );

      await _chargerBudgets();
    } catch (error) {
      debugPrint(
        'Erreur modification budget : $error',
      );

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _afficherMessage(
        'Impossible de modifier le budget.',
        false,
      );
    }
  }

  // ============================================================
  // SUPPRIMER BUDGET
  // ============================================================

  Future<void> _supprimerBudget(
    Map<String, dynamic> budget,
  ) async {
    final id =
        budget['id']?.toString();

    if (id == null) return;

    final confirmation =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cardColor,
          title: Text(
            'Supprimer le budget',
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Voulez-vous vraiment supprimer '
            'le budget « ${budget['name']} » ?',
            style: TextStyle(
              color: _secondaryTextColor,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor: _red,
                foregroundColor: Colors.white,
              ),
              child:
                  const Text('Supprimer'),
            ),
          ],
        );
      },
    );

    if (confirmation != true) return;

    try {
      await _supabase
          .from('budgets')
          .delete()
          .eq('id', id);

      if (!mounted) return;

      _afficherMessage(
        'Budget supprimé.',
        true,
      );

      await _chargerBudgets();
    } catch (error) {
      debugPrint(
        'Erreur suppression budget : $error',
      );

      _afficherMessage(
        'Impossible de supprimer le budget.',
        false,
      );
    }
  }

  // ============================================================
  // FORMULAIRE BUDGET
  // ============================================================

  Future<void> _ouvrirFormulaireBudget({
    Map<String, dynamic>? budget,
  }) async {
    final bool modification =
        budget != null;

    final nameController =
        TextEditingController(
      text:
          budget?['name']?.toString() ?? '',
    );

    final amountController =
        TextEditingController(
      text:
          budget?['amount']?.toString() ?? '',
    );

    // ----------------------------------------------------------
    // CATÉGORIE
    // NULL = GLOBAL
    // ----------------------------------------------------------

    String? categoryId =
        budget?['category_id']?.toString();

    String period =
        budget?['period']?.toString() ??
            'Mensuel';

    DateTime startDate =
        _parseDate(
              budget?['start_date'],
            ) ??
            DateTime(
              DateTime.now().year,
              DateTime.now().month,
              1,
            );

    DateTime endDate =
        _parseDate(
              budget?['end_date'],
            ) ??
            DateTime(
              DateTime.now().year,
              DateTime.now().month + 1,
              0,
            );

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (
            context,
            setModalState,
          ) {
            // ==================================================
            // APPLIQUER PÉRIODE
            // ==================================================

            void appliquerPeriode(
              String nouvellePeriode,
            ) {
              final now =
                  DateTime.now();

              setModalState(() {
                period =
                    nouvellePeriode;

                if (nouvellePeriode ==
                    'Mensuel') {
                  startDate = DateTime(
                    now.year,
                    now.month,
                    1,
                  );

                  endDate = DateTime(
                    now.year,
                    now.month + 1,
                    0,
                  );
                } else if (
                    nouvellePeriode ==
                        'Hebdomadaire') {
                  final debut =
                      now.subtract(
                    Duration(
                      days:
                          now.weekday - 1,
                    ),
                  );

                  startDate = DateTime(
                    debut.year,
                    debut.month,
                    debut.day,
                  );

                  endDate =
                      startDate.add(
                    const Duration(
                      days: 6,
                    ),
                  );
                } else if (
                    nouvellePeriode ==
                        'Annuel') {
                  startDate = DateTime(
                    now.year,
                    1,
                    1,
                  );

                  endDate = DateTime(
                    now.year,
                    12,
                    31,
                  );
                }
              });
            }

            // ==================================================
            // NOM DE LA CATÉGORIE
            // ==================================================

            String nomCategorie() {
              if (categoryId == null) {
                return 'Toutes les dépenses';
              }

              for (final category
                  in _categories) {
                if (category['id']
                        ?.toString() ==
                    categoryId) {
                  return category['name']
                          ?.toString() ??
                      'Catégorie';
                }
              }

              return 'Catégorie';
            }

            return Container(
              padding:
                  EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom:
                    MediaQuery.of(context)
                            .viewInsets
                            .bottom +
                        20,
              ),
              decoration:
                  BoxDecoration(
                color: _cardColor,
                borderRadius:
                    const BorderRadius
                        .vertical(
                  top: Radius.circular(28),
                ),
              ),
              child:
                  SingleChildScrollView(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    // ==========================================
                    // TITRE
                    // ==========================================

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            modification
                                ? 'Modifier le budget'
                                : 'Nouveau budget',
                            style:
                                TextStyle(
                              fontSize: 21,
                              fontWeight:
                                  FontWeight.bold,
                              color:
                                  _textColor,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Navigator.pop(
                              sheetContext,
                            );
                          },
                          icon: Icon(
                            Icons.close,
                            color:
                                _secondaryTextColor,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 20,
                    ),

                    // ==========================================
                    // TYPE DE BUDGET
                    // ==========================================

                    Text(
                      'Type de budget',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            FontWeight.w600,
                        color:
                            _textColor,
                      ),
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    Container(
                      width:
                          double.infinity,
                      padding:
                          const EdgeInsets
                              .all(4),
                      decoration:
                          BoxDecoration(
                        color:
                            _inputColor,
                        borderRadius:
                            BorderRadius
                                .circular(
                          14,
                        ),
                        border:
                            Border.all(
                          color:
                              _borderColor,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child:
                                GestureDetector(
                              onTap: () {
                                setModalState(
                                  () {
                                    categoryId =
                                        null;

                                    if (nameController
                                        .text
                                        .trim()
                                        .isEmpty) {
                                      nameController
                                              .text =
                                          'Budget global';
                                    }
                                  },
                                );
                              },
                              child:
                                  Container(
                                padding:
                                    const EdgeInsets
                                        .symmetric(
                                  vertical:
                                      12,
                                ),
                                decoration:
                                    BoxDecoration(
                                  color: categoryId ==
                                          null
                                      ? _blue
                                      : Colors
                                          .transparent,
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    11,
                                  ),
                                ),
                                child:
                                    Center(
                                  child: Text(
                                    'Global',
                                    style:
                                        TextStyle(
                                      color: categoryId ==
                                              null
                                          ? Colors
                                              .white
                                          : _secondaryTextColor,
                                      fontWeight:
                                          FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child:
                                GestureDetector(
                              onTap: () {
                                if (_categories
                                    .isEmpty) {
                                  _afficherMessage(
                                    'Aucune catégorie de dépense disponible.',
                                    false,
                                  );
                                  return;
                                }

                                setModalState(
                                  () {
                                    categoryId ??=
                                        _categories
                                            .first['id']
                                            ?.toString();

                                    if (nameController
                                        .text
                                        .trim()
                                        .isEmpty ||
                                        nameController
                                                .text
                                                .trim() ==
                                            'Budget global') {
                                      nameController
                                              .text =
                                          nomCategorie();
                                    }
                                  },
                                );
                              },
                              child:
                                  Container(
                                padding:
                                    const EdgeInsets
                                        .symmetric(
                                  vertical:
                                      12,
                                ),
                                decoration:
                                    BoxDecoration(
                                  color: categoryId !=
                                          null
                                      ? _blue
                                      : Colors
                                          .transparent,
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    11,
                                  ),
                                ),
                                child:
                                    Center(
                                  child: Text(
                                    'Catégorie',
                                    style:
                                        TextStyle(
                                      color: categoryId !=
                                              null
                                          ? Colors
                                              .white
                                          : _secondaryTextColor,
                                      fontWeight:
                                          FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    // ==========================================
                    // CATÉGORIE
                    // ==========================================

                    if (categoryId != null) ...[
                      Text(
                        'Catégorie',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              FontWeight.w600,
                          color:
                              _textColor,
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),

                      DropdownButtonFormField<
                          String>(
                        value: categoryId,
                        dropdownColor:
                            _cardColor,
                        style: TextStyle(
                          color:
                              _textColor,
                        ),
                        decoration:
                            InputDecoration(
                          filled: true,
                          fillColor:
                              _inputColor,
                          prefixIcon:
                              Icon(
                            Icons
                                .category_outlined,
                            color:
                                _blue,
                          ),
                          border:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              14,
                            ),
                            borderSide:
                                BorderSide(
                              color:
                                  _borderColor,
                            ),
                          ),
                          enabledBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              14,
                            ),
                            borderSide:
                                BorderSide(
                              color:
                                  _borderColor,
                            ),
                          ),
                        ),
                        items: _categories
                            .map(
                          (category) {
                            final id =
                                category[
                                        'id']
                                    ?.toString();

                            final name =
                                category[
                                        'name']
                                    ?.toString() ??
                                    'Catégorie';

                            if (id ==
                                null) {
                              return null;
                            }

                            return DropdownMenuItem<
                                String>(
                              value: id,
                              child:
                                  Text(
                                name,
                              ),
                            );
                          },
                        )
                            .whereType<
                                DropdownMenuItem<
                                    String>>()
                            .toList(),
                        onChanged:
                            (value) {
                          if (value ==
                              null) {
                            return;
                          }

                          setModalState(
                            () {
                              categoryId =
                                  value;

                              final nom =
                                  nomCategorie();

                              if (nameController
                                  .text
                                  .trim()
                                  .isEmpty ||
                                  nameController
                                          .text
                                          .trim() ==
                                      'Budget global') {
                                nameController
                                        .text =
                                    nom;
                              }
                            },
                          );
                        },
                      ),

                      const SizedBox(
                        height: 16,
                      ),
                    ],

                    // ==========================================
                    // NOM
                    // ==========================================

                    Text(
                      'Nom du budget',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            FontWeight.w600,
                        color:
                            _textColor,
                      ),
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    TextField(
                      controller:
                          nameController,
                      style: TextStyle(
                        color:
                            _textColor,
                      ),
                      decoration:
                          InputDecoration(
                        hintText:
                            categoryId ==
                                    null
                                ? 'Ex : Budget global'
                                : 'Ex : Alimentation',
                        hintStyle:
                            TextStyle(
                          color:
                              _secondaryTextColor,
                        ),
                        prefixIcon:
                            Icon(
                          Icons
                              .account_balance_wallet_outlined,
                          color:
                              _blue,
                        ),
                        filled: true,
                        fillColor:
                            _inputColor,
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            14,
                          ),
                          borderSide:
                              BorderSide(
                            color:
                                _borderColor,
                          ),
                        ),
                        enabledBorder:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            14,
                          ),
                          borderSide:
                              BorderSide(
                            color:
                                _borderColor,
                          ),
                        ),
                        focusedBorder:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            14,
                          ),
                          borderSide:
                              const BorderSide(
                            color:
                                _blue,
                            width: 2,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    // ==========================================
                    // MONTANT
                    // ==========================================

                    Text(
                      'Montant du budget',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            FontWeight.w600,
                        color:
                            _textColor,
                      ),
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    TextField(
                      controller:
                          amountController,
                      keyboardType:
                          const TextInputType
                              .numberWithOptions(
                        decimal: true,
                      ),
                      style: TextStyle(
                        color:
                            _textColor,
                        fontSize: 18,
                        fontWeight:
                            FontWeight.bold,
                      ),
                      decoration:
                          InputDecoration(
                        hintText: '0',
                        hintStyle:
                            TextStyle(
                          color:
                              _secondaryTextColor,
                        ),
                        suffixText:
                            'FCFA',
                        suffixStyle:
                            const TextStyle(
                          color:
                              _blue,
                          fontWeight:
                              FontWeight.bold,
                        ),
                        prefixIcon:
                            Icon(
                          Icons
                              .payments_outlined,
                          color:
                              _blue,
                        ),
                        filled: true,
                        fillColor:
                            _inputColor,
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            14,
                          ),
                          borderSide:
                              BorderSide(
                            color:
                                _borderColor,
                          ),
                        ),
                        enabledBorder:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            14,
                          ),
                          borderSide:
                              BorderSide(
                            color:
                                _borderColor,
                          ),
                        ),
                        focusedBorder:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            14,
                          ),
                          borderSide:
                              const BorderSide(
                            color:
                                _blue,
                            width: 2,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    // ==========================================
                    // PÉRIODE
                    // ==========================================

                    Text(
                      'Période',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            FontWeight.w600,
                        color:
                            _textColor,
                      ),
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    DropdownButtonFormField<
                        String>(
                      value: period,
                      dropdownColor:
                          _cardColor,
                      style: TextStyle(
                        color:
                            _textColor,
                      ),
                      decoration:
                          InputDecoration(
                        filled: true,
                        fillColor:
                            _inputColor,
                        prefixIcon:
                            Icon(
                          Icons
                              .calendar_month_outlined,
                          color:
                              _blue,
                        ),
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            14,
                          ),
                          borderSide:
                              BorderSide(
                            color:
                                _borderColor,
                          ),
                        ),
                        enabledBorder:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            14,
                          ),
                          borderSide:
                              BorderSide(
                            color:
                                _borderColor,
                          ),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value:
                              'Hebdomadaire',
                          child:
                              Text(
                            'Hebdomadaire',
                          ),
                        ),
                        DropdownMenuItem(
                          value:
                              'Mensuel',
                          child:
                              Text(
                            'Mensuel',
                          ),
                        ),
                        DropdownMenuItem(
                          value:
                              'Annuel',
                          child:
                              Text(
                            'Annuel',
                          ),
                        ),
                      ],
                      onChanged:
                          (value) {
                        if (value ==
                            null) {
                          return;
                        }

                        appliquerPeriode(
                          value,
                        );
                      },
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    // ==========================================
                    // DATES
                    // ==========================================

                    Row(
                      children: [
                        Expanded(
                          child:
                              _buildDateField(
                            label:
                                'Début',
                            date:
                                startDate,
                            onTap:
                                () async {
                              final selected =
                                  await showDatePicker(
                                context:
                                    context,
                                initialDate:
                                    startDate,
                                firstDate:
                                    DateTime(
                                      2020,
                                    ),
                                lastDate:
                                    DateTime(
                                      2100,
                                    ),
                                builder:
                                    (
                                  context,
                                  child,
                                ) {
                                  return Theme(
                                    data:
                                        Theme.of(
                                      context,
                                    ).copyWith(
                                      colorScheme:
                                          _darkMode
                                              ? const ColorScheme.dark(
                                                  primary:
                                                      _blue,
                                                )
                                              : const ColorScheme.light(
                                                  primary:
                                                      _blue,
                                                ),
                                    ),
                                    child:
                                        child!,
                                  );
                                },
                              );

                              if (selected !=
                                  null) {
                                setModalState(
                                  () {
                                    startDate =
                                        selected;

                                    if (endDate
                                        .isBefore(
                                      startDate,
                                    )) {
                                      endDate =
                                          startDate;
                                    }
                                  },
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(
                          width: 12,
                        ),
                        Expanded(
                          child:
                              _buildDateField(
                            label:
                                'Fin',
                            date:
                                endDate,
                            onTap:
                                () async {
                              final selected =
                                  await showDatePicker(
                                context:
                                    context,
                                initialDate:
                                    endDate,
                                firstDate:
                                    startDate,
                                lastDate:
                                    DateTime(
                                      2100,
                                    ),
                                builder:
                                    (
                                  context,
                                  child,
                                ) {
                                  return Theme(
                                    data:
                                        Theme.of(
                                      context,
                                    ).copyWith(
                                      colorScheme:
                                          _darkMode
                                              ? const ColorScheme.dark(
                                                  primary:
                                                      _blue,
                                                )
                                              : const ColorScheme.light(
                                                  primary:
                                                      _blue,
                                                ),
                                    ),
                                    child:
                                        child!,
                                  );
                                },
                              );

                              if (selected !=
                                  null) {
                                setModalState(
                                  () {
                                    endDate =
                                        selected;
                                  },
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 24,
                    ),

                    // ==========================================
                    // BOUTON
                    // ==========================================

                    SizedBox(
                      width:
                          double.infinity,
                      height: 52,
                      child:
                          ElevatedButton(
                        onPressed:
                            _isSaving
                                ? null
                                : () async {
                                    final name =
                                        nameController
                                            .text
                                            .trim();

                                    final amountText =
                                        amountController
                                            .text
                                            .trim()
                                            .replaceAll(
                                              ' ',
                                              '',
                                            )
                                            .replaceAll(
                                              ',',
                                              '.',
                                            );

                                    final amount =
                                        double.tryParse(
                                      amountText,
                                    );

                                    if (name
                                        .isEmpty) {
                                      _afficherMessage(
                                        'Veuillez entrer un nom.',
                                        false,
                                      );
                                      return;
                                    }

                                    if (amount ==
                                            null ||
                                        amount <=
                                            0) {
                                      _afficherMessage(
                                        'Veuillez entrer un montant valide.',
                                        false,
                                      );
                                      return;
                                    }

                                    if (endDate
                                        .isBefore(
                                      startDate,
                                    )) {
                                      _afficherMessage(
                                        'La date de fin doit être après la date de début.',
                                        false,
                                      );
                                      return;
                                    }

                                    if (modification) {
                                      await _modifierBudget(
                                        id: budget![
                                            'id'],
                                        name:
                                            name,
                                        amount:
                                            amount,
                                        period:
                                            period,
                                        startDate:
                                            startDate,
                                        endDate:
                                            endDate,
                                        categoryId:
                                            categoryId,
                                      );
                                    } else {
                                      await _creerBudget(
                                        name:
                                            name,
                                        amount:
                                            amount,
                                        period:
                                            period,
                                        startDate:
                                            startDate,
                                        endDate:
                                            endDate,
                                        categoryId:
                                            categoryId,
                                      );
                                    }
                                  },
                        style:
                            ElevatedButton
                                .styleFrom(
                          backgroundColor:
                              _blue,
                          foregroundColor:
                              Colors.white,
                          elevation: 0,
                          shape:
                              RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              14,
                            ),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth:
                                      2,
                                  color:
                                      Colors.white,
                                ),
                              )
                            : Text(
                                modification
                                    ? 'Enregistrer les modifications'
                                    : 'Créer le budget',
                                style:
                                    const TextStyle(
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    amountController.dispose();
  }

  // ============================================================
  // CHAMP DATE
  // ============================================================

  Widget _buildDateField({
    required String label,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius:
          BorderRadius.circular(14),
      child: Container(
        padding:
            const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        decoration:
            BoxDecoration(
          color: _inputColor,
          borderRadius:
              BorderRadius.circular(14),
          border: Border.all(
            color: _borderColor,
          ),
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color:
                    _secondaryTextColor,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons
                      .calendar_today_outlined,
                  size: 16,
                  color: _blue,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    _formatDate(date),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          FontWeight.w600,
                      color: _textColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CARTE BUDGET
  // ============================================================

  Widget _buildBudgetCard(
    Map<String, dynamic> budget,
  ) {
    final id =
        budget['id']?.toString() ?? '';

    final amount =
        double.tryParse(
              budget['amount']
                      ?.toString() ??
                  '',
            ) ??
            0;

    final depense =
        _depensesParBudget[id] ?? 0;

    final restant =
        amount - depense;

    double pourcentage = 0;

    if (amount > 0) {
      pourcentage =
          depense / amount;
    }

    final pourcentageAffiche =
        pourcentage.clamp(
      0.0,
      1.0,
    );

    final bool depasse =
        depense > amount;

    final bool attention =
        !depasse &&
            pourcentage >= 0.80;

    Color couleur;

    if (depasse) {
      couleur = _red;
    } else if (attention) {
      couleur = _orange;
    } else {
      couleur = _blue;
    }

    final startDate =
        _parseDate(
      budget['start_date'],
    );

    final endDate =
        _parseDate(
      budget['end_date'],
    );

    final categoryId =
        budget['category_id']
            ?.toString();

    final bool estGlobal =
        categoryId == null ||
            categoryId.isEmpty;

    String nomCategorie =
        'Toutes les dépenses';

    if (!estGlobal) {
      for (final category
          in _categories) {
        if (category['id']
                ?.toString() ==
            categoryId) {
          nomCategorie =
              category['name']
                      ?.toString() ??
                  'Catégorie';
          break;
        }
      }
    }

    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),
      padding:
          const EdgeInsets.all(16),
      decoration:
          BoxDecoration(
        color: _cardColor,
        borderRadius:
            BorderRadius.circular(
          18,
        ),
        border: Border.all(
          color: _borderColor,
        ),
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(
              alpha:
                  _darkMode
                      ? 0.08
                      : 0.04,
            ),
            blurRadius: 10,
            offset:
                const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          // ======================================================
          // NOM + MENU
          // ======================================================

          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration:
                    BoxDecoration(
                  color: couleur
                      .withValues(
                    alpha: 0.12,
                  ),
                  borderRadius:
                      BorderRadius
                          .circular(
                    12,
                  ),
                ),
                child: Icon(
                  estGlobal
                      ? Icons
                          .account_balance_wallet_outlined
                      : Icons
                          .category_outlined,
                  color: couleur,
                  size: 21,
                ),
              ),

              const SizedBox(
                width: 12,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      budget['name']
                              ?.toString() ??
                          'Budget',
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          TextStyle(
                        fontSize: 15,
                        fontWeight:
                            FontWeight
                                .bold,
                        color:
                            _textColor,
                      ),
                    ),

                    const SizedBox(
                      height: 3,
                    ),

                    Row(
                      children: [
                        Container(
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal:
                                7,
                            vertical:
                                3,
                          ),
                          decoration:
                              BoxDecoration(
                            color: estGlobal
                                ? _blue.withValues(
                                    alpha:
                                        0.10,
                                  )
                                : _orange.withValues(
                                    alpha:
                                        0.10,
                                  ),
                            borderRadius:
                                BorderRadius
                                    .circular(
                              6,
                            ),
                          ),
                          child: Text(
                            estGlobal
                                ? 'GLOBAL'
                                : nomCategorie,
                            style:
                                TextStyle(
                              fontSize:
                                  9,
                              fontWeight:
                                  FontWeight
                                      .bold,
                              color:
                                  estGlobal
                                      ? _blue
                                      : _orange,
                            ),
                          ),
                        ),

                        const SizedBox(
                          width: 6,
                        ),

                        Text(
                          budget['period']
                                  ?.toString() ??
                              '',
                          style:
                              TextStyle(
                            fontSize:
                                10,
                            color:
                                _secondaryTextColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              PopupMenuButton<
                  String>(
                icon: Icon(
                  Icons.more_vert,
                  color:
                      _secondaryTextColor,
                ),
                color:
                    _cardColor,
                onSelected:
                    (value) {
                  if (value ==
                      'modifier') {
                    _ouvrirFormulaireBudget(
                      budget:
                          budget,
                    );
                  } else if (
                      value ==
                          'supprimer') {
                    _supprimerBudget(
                      budget,
                    );
                  }
                },
                itemBuilder:
                    (context) {
                  return [
                    PopupMenuItem(
                      value:
                          'modifier',
                      child: Row(
                        children: [
                          const Icon(
                            Icons
                                .edit_outlined,
                            size:
                                18,
                            color:
                                _blue,
                          ),
                          const SizedBox(
                            width: 10,
                          ),
                          Text(
                            'Modifier',
                            style:
                                TextStyle(
                              color:
                                  _textColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value:
                          'supprimer',
                      child: Row(
                        children: [
                          const Icon(
                            Icons
                                .delete_outline,
                            size:
                                18,
                            color:
                                _red,
                          ),
                          const SizedBox(
                            width: 10,
                          ),
                          Text(
                            'Supprimer',
                            style:
                                TextStyle(
                              color:
                                  _red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ];
                },
              ),
            ],
          ),

          const SizedBox(
            height: 16,
          ),

          // ======================================================
          // MONTANTS
          // ======================================================

          Row(
            crossAxisAlignment:
                CrossAxisAlignment
                    .end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'Dépensé',
                      style:
                          TextStyle(
                        fontSize: 10,
                        color:
                            _secondaryTextColor,
                      ),
                    ),
                    const SizedBox(
                      height: 3,
                    ),
                    Text(
                      _formatMoney(
                        depense,
                      ),
                      style:
                          TextStyle(
                        fontSize: 16,
                        fontWeight:
                            FontWeight
                                .bold,
                        color:
                            couleur,
                      ),
                    ),
                  ],
                ),
              ),

              Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .end,
                children: [
                  Text(
                    'Budget',
                    style:
                        TextStyle(
                      fontSize: 10,
                      color:
                          _secondaryTextColor,
                    ),
                  ),
                  const SizedBox(
                    height: 3,
                  ),
                  Text(
                    _formatMoney(
                      amount,
                    ),
                    style:
                        TextStyle(
                      fontSize: 13,
                      fontWeight:
                          FontWeight
                              .w600,
                      color:
                          _textColor,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(
            height: 12,
          ),

          // ======================================================
          // BARRE
          // ======================================================

          ClipRRect(
            borderRadius:
                BorderRadius
                    .circular(
              20,
            ),
            child:
                LinearProgressIndicator(
              value:
                  pourcentageAffiche,
              minHeight: 9,
              backgroundColor:
                  _darkMode
                      ? const Color(
                          0xFF334155,
                        )
                      : const Color(
                          0xFFE2E8F0,
                        ),
              valueColor:
                  AlwaysStoppedAnimation<
                      Color>(
                couleur,
              ),
            ),
          ),

          const SizedBox(
            height: 9,
          ),

          // ======================================================
          // POURCENTAGE + RESTANT
          // ======================================================

          Row(
            children: [
              Text(
                '${(pourcentage * 100).toStringAsFixed(0)} % utilisé',
                style:
                    TextStyle(
                  fontSize: 10,
                  color:
                      _secondaryTextColor,
                ),
              ),

              const Spacer(),

              Text(
                depasse
                    ? 'Dépassement : ${_formatMoney(depense - amount)}'
                    : 'Restant : ${_formatMoney(restant)}',
                style:
                    TextStyle(
                  fontSize: 10,
                  fontWeight:
                      FontWeight
                          .w600,
                  color:
                      couleur,
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 10,
          ),

          // ======================================================
          // PÉRIODE
          // ======================================================

          if (startDate != null &&
              endDate != null)
            Row(
              children: [
                Icon(
                  Icons
                      .date_range_outlined,
                  size: 14,
                  color:
                      _secondaryTextColor,
                ),
                const SizedBox(
                  width: 5,
                ),
                Text(
                  '${_formatDate(startDate)} → ${_formatDate(endDate)}',
                  style:
                      TextStyle(
                    fontSize: 10,
                    color:
                        _secondaryTextColor,
                  ),
                ),
              ],
            ),

          // ======================================================
          // AVERTISSEMENT
          // ======================================================

          if (depasse) ...[
            const SizedBox(
              height: 12,
            ),
            _buildStatusMessage(
              icon: Icons
                  .warning_amber_rounded,
              text:
                  'Ce budget est dépassé.',
              color: _red,
            ),
          ] else if (attention) ...[
            const SizedBox(
              height: 12,
            ),
            _buildStatusMessage(
              icon: Icons
                  .info_outline,
              text:
                  'Attention, vous approchez de la limite.',
              color: _orange,
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // MESSAGE D'ÉTAT
  // ============================================================

  Widget _buildStatusMessage({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration:
          BoxDecoration(
        color: color.withValues(
          alpha: 0.10,
        ),
        borderRadius:
            BorderRadius.circular(
          10,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: color,
          ),
          const SizedBox(
            width: 7,
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 10,
                fontWeight:
                    FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RÉSUMÉ GLOBAL
  // ============================================================

  Widget _buildResume() {
    double totalBudget = 0;
    double totalDepenses = 0;

    for (final budget
        in _budgets) {
      final id =
          budget['id']
                  ?.toString() ??
              '';

      final amount =
          double.tryParse(
                budget['amount']
                        ?.toString() ??
                    '',
              ) ??
              0;

      totalBudget += amount;

      totalDepenses +=
          _depensesParBudget[
                  id] ??
              0;
    }

    final restant =
        totalBudget -
            totalDepenses;

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(18),
      decoration:
          const BoxDecoration(
        gradient:
            LinearGradient(
          colors: [
            _blue,
            _blueDark,
          ],
          begin:
              Alignment.topLeft,
          end:
              Alignment.bottomRight,
        ),
        borderRadius:
            BorderRadius.all(
          Radius.circular(20),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,
        children: [
          const Text(
            'RÉSUMÉ DES BUDGETS',
            style:
                TextStyle(
              color:
                  Colors.white70,
              fontSize: 10,
              fontWeight:
                  FontWeight.bold,
              letterSpacing:
                  0.6,
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          Text(
            _formatMoney(
              totalBudget,
            ),
            style:
                const TextStyle(
              color:
                  Colors.white,
              fontSize: 25,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 16,
          ),

          Row(
            children: [
              Expanded(
                child:
                    _buildResumeItem(
                  icon: Icons
                      .trending_down,
                  label:
                      'Dépensé',
                  value:
                      _formatMoney(
                    totalDepenses,
                  ),
                  color:
                      Colors.redAccent,
                ),
              ),
              Expanded(
                child:
                    _buildResumeItem(
                  icon: Icons
                      .account_balance_wallet_outlined,
                  label:
                      'Restant',
                  value:
                      _formatMoney(
                    restant,
                  ),
                  color:
                      Colors.greenAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ITEM RÉSUMÉ
  // ============================================================

  Widget _buildResumeItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration:
              BoxDecoration(
            color:
                Colors.white
                    .withValues(
              alpha: 0.18,
            ),
            borderRadius:
                BorderRadius.circular(
              9,
            ),
          ),
          child: Icon(
            icon,
            color: color,
            size: 17,
          ),
        ),

        const SizedBox(
          width: 8,
        ),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment
                    .start,
            children: [
              Text(
                label,
                style:
                    const TextStyle(
                  color:
                      Colors.white70,
                  fontSize: 10,
                ),
              ),

              const SizedBox(
                height: 2,
              ),

              Text(
                value,
                maxLines: 1,
                overflow:
                    TextOverflow
                        .ellipsis,
                style:
                    TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight:
                      FontWeight
                          .bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // DATE
  // ============================================================

  DateTime? _parseDate(
    dynamic value,
  ) {
    if (value == null) {
      return null;
    }

    try {
      return DateTime.parse(
        value.toString(),
      );
    } catch (_) {
      return null;
    }
  }

  String _formatDateForSupabase(
    DateTime date,
  ) {
    final year =
        date.year.toString()
            .padLeft(4, '0');

    final month =
        date.month.toString()
            .padLeft(2, '0');

    final day =
        date.day.toString()
            .padLeft(2, '0');

    return '$year-$month-$day';
  }

  String _formatDate(
    DateTime? date,
  ) {
    if (date == null) {
      return '--/--/----';
    }

    final day =
        date.day.toString()
            .padLeft(2, '0');

    final month =
        date.month.toString()
            .padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  // ============================================================
  // ARGENT
  // ============================================================

  String _formatMoney(
    double amount,
  ) {
    final rounded =
        amount.round().toString();

    final buffer =
        StringBuffer();

    for (
      int i = 0;
      i < rounded.length;
      i++
    ) {
      if (i > 0 &&
          (rounded.length - i) %
                  3 ==
              0) {
        buffer.write(' ');
      }

      buffer.write(
        rounded[i],
      );
    }

    return '${buffer.toString()} FCFA';
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _afficherMessage(
    String message,
    bool success,
  ) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content:
            Text(message),
        backgroundColor:
            success
                ? _green
                : _red,
        behavior:
            SnackBarBehavior
                .floating,
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor:
            _pageDarkBackground,
        body: Center(
          child:
              Container(
            constraints:
                const BoxConstraints(
              maxWidth: 460,
            ),
            height:
                double.infinity,
            color:
                _backgroundColor,
            child:
                const Center(
              child:
                  CircularProgressIndicator(
                color:
                    _blue,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor:
          _pageDarkBackground,

      body: SafeArea(
        child: Center(
          child: Container(
            width:
                double.infinity,
            constraints:
                const BoxConstraints(
              maxWidth: 460,
            ),
            color:
                _backgroundColor,
            child:
                Column(
              children: [
                // ==============================================
                // EN-TÊTE
                // ==============================================

                Container(
                  color:
                      _backgroundColor,
                  padding:
                      const EdgeInsets
                          .fromLTRB(
                    20,
                    14,
                    12,
                    10,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          Navigator.pop(
                            context,
                          );
                        },
                        icon:
                            Icon(
                          Icons
                              .arrow_back_ios_new,
                          color:
                              _textColor,
                          size:
                              19,
                        ),
                      ),

                      Expanded(
                        child:
                            Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              'Budgets',
                              style:
                                  TextStyle(
                                color:
                                    _textColor,
                                fontSize:
                                    22,
                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),
                            Text(
                              'Gérez vos dépenses',
                              style:
                                  TextStyle(
                                color:
                                    _secondaryTextColor,
                                fontSize:
                                    11,
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        onPressed:
                            () async {
                          await _chargerCategories();
                          await _chargerBudgets();
                        },
                        icon:
                            Icon(
                          Icons.refresh,
                          color:
                              _textColor,
                        ),
                      ),
                    ],
                  ),
                ),

                // ==============================================
                // CONTENU
                // ==============================================

                Expanded(
                  child:
                      _budgets.isEmpty
                          ? _buildEmptyState()
                          : RefreshIndicator(
                              color:
                                  _blue,
                              onRefresh:
                                  _chargerBudgets,
                              child:
                                  SingleChildScrollView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  100,
                                ),
                                child:
                                    Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _buildResume(),

                                    const SizedBox(
                                      height: 22,
                                    ),

                                    Row(
                                      children: [
                                        Expanded(
                                          child:
                                              Text(
                                            'Mes budgets',
                                            style:
                                                TextStyle(
                                              fontSize:
                                                  17,
                                              fontWeight:
                                                  FontWeight.bold,
                                              color:
                                                  _textColor,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${_budgets.length} budget${_budgets.length > 1 ? 's' : ''}',
                                          style:
                                              TextStyle(
                                            fontSize:
                                                11,
                                            color:
                                                _secondaryTextColor,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(
                                      height: 12,
                                    ),

                                    ..._budgets.map(
                                      _buildBudgetCard,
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

      // ========================================================
      // BOUTON +
      // ========================================================

      floatingActionButton:
          FloatingActionButton(
        onPressed: () {
          _ouvrirFormulaireBudget();
        },
        backgroundColor:
            _blue,
        foregroundColor:
            Colors.white,
        elevation: 5,
        child:
            const Icon(
          Icons.add,
          size: 28,
        ),
      ),
    );
  }

  // ============================================================
  // ÉTAT VIDE
  // ============================================================

  Widget _buildEmptyState() {
    return RefreshIndicator(
      color: _blue,
      onRefresh:
          _chargerBudgets,
      child: ListView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding:
            const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 50,
        ),
        children: [
          Container(
            width: 90,
            height: 90,
            margin:
                const EdgeInsets.only(
              bottom: 20,
            ),
            decoration:
                BoxDecoration(
              color:
                  _blue.withValues(
                alpha: 0.10,
              ),
              shape:
                  BoxShape.circle,
            ),
            child:
                const Icon(
              Icons
                  .account_balance_wallet_outlined,
              size: 42,
              color: _blue,
            ),
          ),

          Text(
            'Aucun budget',
            textAlign:
                TextAlign.center,
            style:
                TextStyle(
              fontSize: 20,
              fontWeight:
                  FontWeight.bold,
              color:
                  _textColor,
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          Text(
            'Créez un budget global pour contrôler '
            'toutes vos dépenses ou un budget '
            'pour une catégorie précise.',
            textAlign:
                TextAlign.center,
            style:
                TextStyle(
              fontSize: 13,
              height: 1.5,
              color:
                  _secondaryTextColor,
            ),
          ),

          const SizedBox(
            height: 24,
          ),

          SizedBox(
            height: 50,
            child:
                ElevatedButton.icon(
              onPressed: () {
                _ouvrirFormulaireBudget();
              },
              icon:
                  const Icon(
                Icons.add,
              ),
              label:
                  const Text(
                'Créer mon premier budget',
              ),
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    _blue,
                foregroundColor:
                    Colors.white,
                elevation: 0,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius
                          .circular(
                    14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

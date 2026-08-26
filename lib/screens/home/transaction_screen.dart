import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() =>
      _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // ETAT
  // ============================================================

  String _selectedFilter = 'all';

  final TextEditingController _searchController =
      TextEditingController();

  String _searchQuery = '';

  bool _isLoading = true;
  bool _isRefreshing = false;

  List<Map<String, dynamic>> _transactions = [];

  // ============================================================
  // COULEURS
  // ============================================================

  static const Color _blue =
      Color(0xFF3B82F6);

  static const Color _blueDark =
      Color(0xFF1D4ED8);

  static const Color _green =
      Color(0xFF10B981);

  static const Color _red =
      Color(0xFFEF4444);

  static const Color _background =
      Color(0xFFF8FAFC);

  static const Color _text =
      Color(0xFF0F172A);

  static const Color _secondary =
      Color(0xFF64748B);

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _searchController.addListener(
      _onSearchChanged,
    );

    _chargerTransactions();
  }

  // ============================================================
  // RECHERCHE
  // ============================================================

  void _onSearchChanged() {
    if (!mounted) return;

    setState(() {
      _searchQuery =
          _searchController.text
              .trim()
              .toLowerCase();
    });
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _searchController.removeListener(
      _onSearchChanged,
    );

    _searchController.dispose();

    super.dispose();
  }

  // ============================================================
  // UTILISATEUR CONNECTE
  // ============================================================

  String? get _userId {
    return _supabase.auth.currentUser?.id;
  }

  // ============================================================
  // ACTUALISER
  // ============================================================

  Future<void> _actualiserTransactions() async {
    if (_isRefreshing) return;

    if (mounted) {
      setState(() {
        _isRefreshing = true;
      });
    }

    await _chargerTransactions(
      showLoading: false,
    );

    if (!mounted) return;

    setState(() {
      _isRefreshing = false;
    });
  }

  // ============================================================
  // CHARGER LES TRANSACTIONS
  // ============================================================

  Future<void> _chargerTransactions({
    bool showLoading = true,
  }) async {
    final userId = _userId;

    if (userId == null) {
      if (!mounted) return;

      setState(() {
        _transactions = [];
        _isLoading = false;
      });

      return;
    }

    if (showLoading && mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      // ========================================================
      // 1. TRANSACTIONS
      // ========================================================

      final response = await _supabase
          .from('transactions')
          .select(
            '''
            id,
            user_id,
            amount,
            type,
            note,
            date,
            created_at
            ''',
          )
          .eq(
            'user_id',
            userId,
          )
          .order(
            'date',
            ascending: false,
          )
          .order(
            'created_at',
            ascending: false,
          );

      final List<Map<String, dynamic>>
          transactions =
          List<Map<String, dynamic>>.from(
        response,
      );

      debugPrint(
        'TRANSACTIONS RECUPEREES : '
        '${transactions.length}',
      );

      // ========================================================
      // 2. AUCUNE TRANSACTION
      // ========================================================

      if (transactions.isEmpty) {
        if (!mounted) return;

        setState(() {
          _transactions = [];
          _isLoading = false;
        });

        return;
      }

      // ========================================================
      // 3. IDS TRANSACTIONS
      // ========================================================

      final List<String> transactionIds =
          transactions
              .map(
                (transaction) =>
                    transaction['id']?.toString(),
              )
              .where(
                (id) =>
                    id != null &&
                    id.isNotEmpty,
              )
              .cast<String>()
              .toList();

      // ========================================================
      // 4. CATEGORIES
      // ========================================================

      final categoriesResponse =
          await _supabase
              .from('categories')
              .select(
                '''
                id,
                user_id,
                name,
                icon,
                type
                ''',
              )
              .eq(
                'user_id',
                userId,
              );

      final List<Map<String, dynamic>>
          categories =
          List<Map<String, dynamic>>.from(
        categoriesResponse,
      );

      // ========================================================
      // 5. MAP CATEGORIES
      // ========================================================

      final Map<String, Map<String, dynamic>>
          categoriesMap = {};

      for (final category in categories) {
        final categoryId =
            category['id']?.toString();

        if (categoryId == null ||
            categoryId.isEmpty) {
          continue;
        }

        categoriesMap[categoryId] =
            category;
      }

      // ========================================================
      // 6. ASSOCIATIONS
      // ========================================================

      final List<Map<String, dynamic>>
          associations = [];

      if (transactionIds.isNotEmpty) {
        final associationsResponse =
            await _supabase
                .from(
                  'transaction_categories',
                )
                .select(
                  '''
                  transaction_id,
                  category_id
                  ''',
                )
                .inFilter(
                  'transaction_id',
                  transactionIds,
                );

        associations.addAll(
          List<Map<String, dynamic>>.from(
            associationsResponse,
          ),
        );
      }

      // ========================================================
      // 7. TRANSACTION -> CATEGORIES
      // ========================================================

      final Map<
          String,
          List<Map<String, dynamic>>>
          categoriesParTransaction = {};

      for (final association
          in associations) {
        final transactionId =
            association['transaction_id']
                ?.toString();

        final categoryId =
            association['category_id']
                ?.toString();

        if (transactionId == null ||
            transactionId.isEmpty ||
            categoryId == null ||
            categoryId.isEmpty) {
          continue;
        }

        final category =
            categoriesMap[categoryId];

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

      // ========================================================
      // 8. AJOUTER LES CATEGORIES
      // ========================================================

      for (final transaction
          in transactions) {
        final transactionId =
            transaction['id']?.toString();

        if (transactionId == null ||
            transactionId.isEmpty) {
          transaction['categories'] = [];
          continue;
        }

        transaction['categories'] =
            categoriesParTransaction[
                    transactionId] ??
                [];
      }

      // ========================================================
      // 9. TRI
      // ========================================================

      transactions.sort(
        (a, b) {
          return _getTransactionDateTime(
            b,
          ).compareTo(
            _getTransactionDateTime(
              a,
            ),
          );
        },
      );

      // ========================================================
      // 10. INTERFACE
      // ========================================================

      if (!mounted) return;

      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint(
        '===========================================',
      );

      debugPrint(
        'ERREUR CHARGEMENT TRANSACTIONS',
      );

      debugPrint(
        error.toString(),
      );

      debugPrint(
        stackTrace.toString(),
      );

      debugPrint(
        '===========================================',
      );

      if (!mounted) return;

      setState(() {
        _transactions = [];
        _isLoading = false;
      });

      _afficherMessage(
        'Impossible de charger les transactions.',
        false,
      );
    }
  }

  // ============================================================
  // DATE TRANSACTION
  // ============================================================

  DateTime _getTransactionDateTime(
    Map<String, dynamic> transaction,
  ) {
    final dateValue =
        transaction['date']?.toString();

    if (dateValue != null &&
        dateValue.isNotEmpty) {
      final parsed =
          DateTime.tryParse(
        dateValue,
      );

      if (parsed != null) {
        return parsed;
      }
    }

    final createdAt =
        transaction['created_at']
            ?.toString();

    if (createdAt != null &&
        createdAt.isNotEmpty) {
      final parsed =
          DateTime.tryParse(
        createdAt,
      );

      if (parsed != null) {
        return parsed;
      }
    }

    return DateTime(1970);
  }

  // ============================================================
  // NORMALISER TYPE
  // ============================================================

  String _normalizeType(
    Map<String, dynamic> transaction,
  ) {
    final type =
        transaction['type']
                ?.toString()
                .trim()
                .toLowerCase() ??
            '';

    switch (type) {
      case 'income':
      case 'revenu':
      case 'revenue':
      case 'recette':
        return 'income';

      case 'expense':
      case 'depense':
      case 'dépense':
      case 'sortie':
        return 'expense';

      default:
        return type;
    }
  }

  // ============================================================
  // FILTRER
  // ============================================================

  List<Map<String, dynamic>>
      _getTransactionsFiltrees() {
    var result =
        List<Map<String, dynamic>>.from(
      _transactions,
    );

    // ----------------------------------------------------------
    // TYPE
    // ----------------------------------------------------------

    if (_selectedFilter != 'all') {
      result = result.where(
        (transaction) {
          final type =
              _normalizeType(
            transaction,
          );

          return type ==
              _selectedFilter;
        },
      ).toList();
    }

    // ----------------------------------------------------------
    // RECHERCHE
    // ----------------------------------------------------------

    if (_searchQuery.isNotEmpty) {
      result = result.where(
        (transaction) {
          final note =
              transaction['note']
                      ?.toString()
                      .toLowerCase() ??
                  '';

          final categories =
              _getCategories(
            transaction,
          );

          final categoriesText =
              categories
                  .map(
                    (category) =>
                        category['name']
                            ?.toString()
                            .toLowerCase() ??
                        '',
                  )
                  .join(' ');

          final amount =
              transaction['amount']
                      ?.toString()
                      .toLowerCase() ??
                  '';

          final type =
              transaction['type']
                      ?.toString()
                      .toLowerCase() ??
                  '';

          final date =
              transaction['date']
                      ?.toString()
                      .toLowerCase() ??
                  '';

          return note.contains(
                _searchQuery,
              ) ||
              categoriesText.contains(
                _searchQuery,
              ) ||
              amount.contains(
                _searchQuery,
              ) ||
              type.contains(
                _searchQuery,
              ) ||
              date.contains(
                _searchQuery,
              );
        },
      ).toList();
    }

    result.sort(
      (a, b) {
        return _getTransactionDateTime(
          b,
        ).compareTo(
          _getTransactionDateTime(
            a,
          ),
        );
      },
    );

    return result;
  }

  // ============================================================
  // CATEGORIES D'UNE TRANSACTION
  // ============================================================

  List<Map<String, dynamic>>
      _getCategories(
    Map<String, dynamic> transaction,
  ) {
    final value =
        transaction['categories'];

    if (value is! List) {
      return [];
    }

    return value
        .whereType<Map>()
        .map(
          (item) =>
              Map<String, dynamic>.from(
            item,
          ),
        )
        .toList();
  }

  // ============================================================
  // ICONES
  // ============================================================

  IconData _stringToIcon(
    String? icon,
  ) {
    switch (
        icon?.toLowerCase().trim()) {
      case 'shopping_cart':
        return Icons
            .shopping_cart_outlined;

      case 'restaurant':
        return Icons
            .restaurant_outlined;

      case 'fastfood':
        return Icons
            .fastfood_outlined;

      case 'home':
        return Icons.home_outlined;

      case 'directions_car':
        return Icons
            .directions_car_outlined;

      case 'local_gas_station':
        return Icons
            .local_gas_station_outlined;

      case 'school':
        return Icons.school_outlined;

      case 'medical_services':
        return Icons
            .medical_services_outlined;

      case 'phone':
        return Icons.phone_outlined;

      case 'wifi':
        return Icons.wifi_outlined;

      case 'sports_soccer':
        return Icons
            .sports_soccer_outlined;

      case 'movie':
        return Icons.movie_outlined;

      case 'flight':
        return Icons.flight_outlined;

      case 'work':
        return Icons.work_outline;

      case 'payments':
        return Icons.payments_outlined;

      case 'account_balance':
        return Icons
            .account_balance_outlined;

      case 'card_giftcard':
        return Icons
            .card_giftcard_outlined;

      case 'receipt_long':
        return Icons
            .receipt_long_outlined;

      case 'shopping_bag':
        return Icons
            .shopping_bag_outlined;

      case 'category':
        return Icons.category_outlined;

      default:
        return Icons.category_outlined;
    }
  }

  // ============================================================
  // MONTANT
  // ============================================================

  double _getAmount(
    Map<String, dynamic> transaction,
  ) {
    final value =
        transaction['amount'];

    if (value == null) {
      return 0;
    }

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value
              .toString()
              .replaceAll(',', '.'),
        ) ??
        0;
  }

  // ============================================================
  // FORMAT MONTANT
  // ============================================================

  String _formatAmount(
    double amount,
  ) {
    return amount
        .toStringAsFixed(0)
        .replaceAllMapped(
          RegExp(
            r'\B(?=(\d{3})+(?!\d))',
          ),
          (match) => ' ',
        );
  }

  // ============================================================
  // FORMAT DATE
  // ============================================================

  String _formatDate(
    String? dateString,
  ) {
    if (dateString == null ||
        dateString.isEmpty) {
      return '';
    }

    try {
      final date =
          DateTime.parse(
        dateString,
      ).toLocal();

      final day =
          date.day.toString().padLeft(
                2,
                '0',
              );

      final month =
          date.month.toString().padLeft(
                2,
                '0',
              );

      final year =
          date.year.toString();

      return '$day/$month/$year';
    } catch (_) {
      return dateString;
    }
  }

  // ============================================================
  // TEXTE CATEGORIES
  // ============================================================

  String _getCategoriesText(
    Map<String, dynamic> transaction,
  ) {
    final categories =
        _getCategories(
      transaction,
    );

    if (categories.isEmpty) {
      return 'Sans catégorie';
    }

    final names = <String>[];

    for (final category
        in categories) {
      final name =
          category['name']?.toString();

      if (name != null &&
          name.trim().isNotEmpty) {
        names.add(name);
      }
    }

    if (names.isEmpty) {
      return 'Sans catégorie';
    }

    return names.join(', ');
  }

  // ============================================================
  // FILTRE
  // ============================================================

  Widget _buildFilterTab(
    String label,
    String value,
  ) {
    final selected =
        _selectedFilter == value;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = value;
          });
        },
        child: AnimatedContainer(
          duration:
              const Duration(
            milliseconds: 200,
          ),
          padding:
              const EdgeInsets.symmetric(
            vertical: 12,
          ),
          decoration:
              BoxDecoration(
            color: selected
                ? _blue
                : Colors.white,
            borderRadius:
                BorderRadius.circular(
              12,
            ),
            border: Border.all(
              color: selected
                  ? _blue
                  : const Color(
                      0xFFE2E8F0,
                    ),
            ),
          ),
          child: Text(
            label,
            textAlign:
                TextAlign.center,
            style: TextStyle(
              color: selected
                  ? Colors.white
                  : _secondary,
              fontWeight:
                  FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ITEM TRANSACTION
  // ============================================================

  Widget _buildTransactionItem(
    Map<String, dynamic> transaction,
  ) {
    final type =
        _normalizeType(
      transaction,
    );

    final isIncome =
        type == 'income';

    final amount =
        _getAmount(
      transaction,
    );

    final note =
        transaction['note']
                ?.toString()
                .trim() ??
            '';

    final title = note.isEmpty
        ? (isIncome
            ? 'Revenu'
            : 'Dépense')
        : note;

    final categories =
        _getCategories(
      transaction,
    );

    IconData icon = isIncome
        ? Icons
            .arrow_downward_rounded
        : Icons.category_outlined;

    if (categories.isNotEmpty) {
      icon = _stringToIcon(
        categories.first['icon']
            ?.toString(),
      );
    }

    final color =
        isIncome ? _green : _red;

    final prefix =
        isIncome ? '+' : '-';

    return Card(
      margin:
          const EdgeInsets.only(
        bottom: 10,
      ),
      elevation: 0,
      color: Colors.white,
      shape:
          RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        side:
            const BorderSide(
          color:
              Color(0xFFE2E8F0),
        ),
      ),
      child: InkWell(
        onTap: () {
          _ouvrirDetailTransaction(
            transaction,
          );
        },
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        child: Padding(
          padding:
              const EdgeInsets.all(
            13,
          ),
          child: Row(
            children: [
              // ==================================================
              // ICON
              // ==================================================

              Container(
                width: 46,
                height: 46,
                decoration:
                    BoxDecoration(
                  color:
                      color.withValues(
                    alpha: 0.10,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    13,
                  ),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 21,
                ),
              ),

              const SizedBox(
                width: 12,
              ),

              // ==================================================
              // INFORMATIONS
              // ==================================================

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        color: _text,
                        fontSize: 14,
                        fontWeight:
                            FontWeight.w600,
                      ),
                    ),

                    const SizedBox(
                      height: 5,
                    ),

                    Text(
                      _getCategoriesText(
                        transaction,
                      ),
                      maxLines: 1,
                      overflow:
                          TextOverflow
                              .ellipsis,
                      style:
                          const TextStyle(
                        color:
                            _secondary,
                        fontSize: 11,
                      ),
                    ),

                    const SizedBox(
                      height: 3,
                    ),

                    Text(
                      _formatDate(
                        transaction[
                                'date']
                            ?.toString(),
                      ),
                      style:
                          const TextStyle(
                        color:
                            _secondary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(
                width: 5,
              ),

              // ==================================================
              // MONTANT
              // ==================================================

              Column(
                crossAxisAlignment:
                    CrossAxisAlignment.end,
                children: [
                  Text(
                    '$prefix${_formatAmount(amount)} XAF',
                    style: TextStyle(
                      color: color,
                      fontSize: 14,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(
                    height: 3,
                  ),

                  // ==================================================
                  // MENU
                  // ==================================================

                  SizedBox(
                    height: 30,
                    width: 30,
                    child:
                        PopupMenuButton<
                            String>(
                      padding:
                          EdgeInsets.zero,
                      icon: const Icon(
                        Icons
                            .more_vert,
                        size: 20,
                        color:
                            _secondary,
                      ),
                      onSelected:
                          (value) {
                        if (value ==
                            'edit') {
                          _modifierTransaction(
                            transaction,
                          );
                        }

                        if (value ==
                            'delete') {
                          _confirmerSuppression(
                            transaction,
                          );
                        }
                      },
                      itemBuilder:
                          (context) {
                        return const [
                          PopupMenuItem<
                              String>(
                            value:
                                'edit',
                            child: Row(
                              children: [
                                Icon(
                                  Icons
                                      .edit_outlined,
                                  size: 19,
                                ),
                                SizedBox(
                                  width: 8,
                                ),
                                Text(
                                  'Modifier',
                                ),
                              ],
                            ),
                          ),
                          PopupMenuItem<
                              String>(
                            value:
                                'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons
                                      .delete_outline,
                                  color:
                                      _red,
                                  size: 19,
                                ),
                                SizedBox(
                                  width: 8,
                                ),
                                Text(
                                  'Supprimer',
                                ),
                              ],
                            ),
                          ),
                        ];
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // DETAIL
  // ============================================================

  void _ouvrirDetailTransaction(
    Map<String, dynamic> transaction,
  ) {
    final type =
        _normalizeType(
      transaction,
    );

    final isIncome =
        type == 'income';

    final amount =
        _getAmount(
      transaction,
    );

    final note =
        transaction['note']
                ?.toString()
                .trim() ??
            '';

    final categories =
        _getCategories(
      transaction,
    );

    final categoriesText =
        _getCategoriesText(
      transaction,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor:
          Colors.transparent,
      builder: (sheetContext) {
        return SafeArea(
          child: Container(
            constraints:
                const BoxConstraints(
              maxWidth: 520,
            ),
            padding:
                const EdgeInsets.all(
              24,
            ),
            decoration:
                const BoxDecoration(
              color: Colors.white,
              borderRadius:
                  BorderRadius.vertical(
                top: Radius.circular(
                  24,
                ),
              ),
            ),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration:
                        BoxDecoration(
                      color:
                          const Color(
                        0xFFE2E8F0,
                      ),
                      borderRadius:
                          BorderRadius
                              .circular(
                        20,
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 20,
                ),

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment
                          .spaceBetween,
                  children: [
                    const Text(
                      'Détail',
                      style:
                          TextStyle(
                        color: _text,
                        fontSize: 20,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.pop(
                          sheetContext,
                        );
                      },
                      icon:
                          const Icon(
                        Icons.close,
                      ),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 16,
                ),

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
                        LinearGradient(
                      colors: isIncome
                          ? const [
                              _green,
                              Color(
                                0xFF059669,
                              ),
                            ]
                          : const [
                              _red,
                              Color(
                                0xFFDC2626,
                              ),
                            ],
                    ),
                    borderRadius:
                        BorderRadius
                            .circular(
                      20,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        isIncome
                            ? 'REVENU'
                            : 'DÉPENSE',
                        style:
                            const TextStyle(
                          color:
                              Colors.white70,
                          fontSize: 11,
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
                        '${isIncome ? '+' : '-'}${_formatAmount(amount)} XAF',
                        style:
                            const TextStyle(
                          color:
                              Colors.white,
                          fontSize: 30,
                          fontWeight:
                              FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(
                  height: 20,
                ),

                _buildDetailRow(
                  'Date',
                  _formatDate(
                    transaction['date']
                        ?.toString(),
                  ),
                ),

                _buildDetailRow(
                  'Catégories',
                  categoriesText,
                ),

                _buildDetailRow(
                  'Type',
                  isIncome
                      ? 'Revenu'
                      : 'Dépense',
                ),

                if (note.isNotEmpty)
                  _buildDetailRow(
                    'Note',
                    note,
                  ),

                const SizedBox(
                  height: 12,
                ),

                if (categories.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children:
                        categories.map(
                      (category) {
                        return Chip(
                          avatar:
                              Icon(
                            _stringToIcon(
                              category[
                                      'icon']
                                  ?.toString(),
                            ),
                            size: 17,
                          ),
                          label:
                              Text(
                            category[
                                        'name']
                                    ?.toString() ??
                                'Catégorie',
                          ),
                        );
                      },
                    ).toList(),
                  ),

                const SizedBox(
                  height: 12,
                ),

                // ==================================================
                // ACTIONS
                // ==================================================

                Row(
                  children: [
                    Expanded(
                      child:
                          OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(
                            sheetContext,
                          );

                          _modifierTransaction(
                            transaction,
                          );
                        },
                        icon:
                            const Icon(
                          Icons
                              .edit_outlined,
                        ),
                        label:
                            const Text(
                          'Modifier',
                        ),
                        style:
                            OutlinedButton
                                .styleFrom(
                          foregroundColor:
                              _blue,
                          side:
                              const BorderSide(
                            color: _blue,
                          ),
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            vertical: 13,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: 10,
                    ),

                    Expanded(
                      child:
                          ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(
                            sheetContext,
                          );

                          _confirmerSuppression(
                            transaction,
                          );
                        },
                        icon:
                            const Icon(
                          Icons
                              .delete_outline,
                        ),
                        label:
                            const Text(
                          'Supprimer',
                        ),
                        style:
                            ElevatedButton
                                .styleFrom(
                          backgroundColor:
                              _red,
                          foregroundColor:
                              Colors.white,
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            vertical: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // DETAIL ROW
  // ============================================================

  Widget _buildDetailRow(
    String label,
    String value,
  ) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 9,
      ),
      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style:
                  const TextStyle(
                color:
                    _secondary,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign:
                  TextAlign.right,
              style:
                  const TextStyle(
                color: _text,
                fontSize: 13,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SUPPRESSION
  // ============================================================

  Future<void> _confirmerSuppression(
    Map<String, dynamic> transaction,
  ) async {
    final amount =
        _getAmount(
      transaction,
    );

    final type =
        _normalizeType(
      transaction,
    );

    final isIncome =
        type == 'income';

    final confirmation =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              18,
            ),
          ),
          title: const Text(
            'Supprimer la transaction ?',
            style: TextStyle(
              fontWeight:
                  FontWeight.bold,
            ),
          ),
          content: Text(
            'Êtes-vous sûr de vouloir '
            'supprimer cette transaction de '
            '${isIncome ? '+' : '-'}'
            '${_formatAmount(amount)} XAF ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child:
                  const Text(
                'Annuler',
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    _red,
                foregroundColor:
                    Colors.white,
              ),
              child:
                  const Text(
                'Supprimer',
              ),
            ),
          ],
        );
      },
    );

    if (confirmation != true) {
      return;
    }

    await _supprimerTransaction(
      transaction,
    );
  }

  // ============================================================
  // SUPPRIMER TRANSACTION
  // ============================================================

  Future<void> _supprimerTransaction(
    Map<String, dynamic> transaction,
  ) async {
    final userId = _userId;

    final transactionId =
        transaction['id']?.toString();

    if (userId == null ||
        transactionId == null ||
        transactionId.isEmpty) {
      _afficherMessage(
        'Impossible de supprimer cette transaction.',
        false,
      );
      return;
    }

    try {
      // ========================================================
      // 1. SUPPRIMER LES ASSOCIATIONS
      // ========================================================

      await _supabase
          .from(
            'transaction_categories',
          )
          .delete()
          .eq(
            'transaction_id',
            transactionId,
          );

      // ========================================================
      // 2. SUPPRIMER LA TRANSACTION
      // ========================================================

      await _supabase
          .from('transactions')
          .delete()
          .eq(
            'id',
            transactionId,
          )
          .eq(
            'user_id',
            userId,
          );

      // ========================================================
      // 3. ACTUALISER
      // ========================================================

      if (!mounted) return;

      _afficherMessage(
        'Transaction supprimée avec succès.',
        true,
      );

      await _chargerTransactions(
        showLoading: false,
      );
    } catch (error) {
      debugPrint(
        'ERREUR SUPPRESSION TRANSACTION : '
        '$error',
      );

      if (!mounted) return;

      _afficherMessage(
        'Impossible de supprimer la transaction.',
        false,
      );
    }
  }

  // ============================================================
  // MODIFIER TRANSACTION
  // ============================================================

  Future<void> _modifierTransaction(
    Map<String, dynamic> transaction,
  ) async {
    final userId = _userId;

    final transactionId =
        transaction['id']?.toString();

    if (userId == null ||
        transactionId == null ||
        transactionId.isEmpty) {
      _afficherMessage(
        'Transaction invalide.',
        false,
      );
      return;
    }

    // ==========================================================
    // CONTROLLERS
    // ==========================================================

    final amountController =
        TextEditingController(
      text: _getAmount(
        transaction,
      ).toStringAsFixed(0),
    );

    final noteController =
        TextEditingController(
      text:
          transaction['note']
                  ?.toString() ??
              '',
    );

    String selectedType =
        _normalizeType(
      transaction,
    );

    DateTime selectedDate =
        _getTransactionDateTime(
      transaction,
    );

    // ==========================================================
    // CATEGORIES DISPONIBLES
    // ==========================================================

    List<Map<String, dynamic>>
        categories = [];

    Set<String>
        selectedCategoryIds = {};

    bool loadingCategories = true;

    try {
      final response =
          await _supabase
              .from('categories')
              .select(
                '''
                id,
                user_id,
                name,
                icon,
                type
                ''',
              )
              .eq(
                'user_id',
                userId,
              );

      categories =
          List<Map<String, dynamic>>.from(
        response,
      );

      for (final category
          in _getCategories(
        transaction,
      )) {
        final id =
            category['id']?.toString();

        if (id != null &&
            id.isNotEmpty) {
          selectedCategoryIds.add(id);
        }
      }

      loadingCategories = false;
    } catch (error) {
      debugPrint(
        'ERREUR CATEGORIES MODIFICATION : '
        '$error',
      );

      loadingCategories = false;
    }

    if (!mounted) {
      amountController.dispose();
      noteController.dispose();
      return;
    }

    // ==========================================================
    // DIALOGUE
    // ==========================================================

    final result =
        await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            dialogContext,
            setDialogState,
          ) {
            final filteredCategories =
                categories
                    .where(
              (category) {
                final type =
                    category['type']
                        ?.toString()
                        .toLowerCase();

                return type ==
                    selectedType;
              },
            ).toList();

            return AlertDialog(
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  20,
                ),
              ),
              title: const Text(
                'Modifier la transaction',
                style: TextStyle(
                  fontWeight:
                      FontWeight.bold,
                ),
              ),
              content:
                  SingleChildScrollView(
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    // ==================================================
                    // TYPE
                    // ==================================================

                    Row(
                      children: [
                        Expanded(
                          child:
                              GestureDetector(
                            onTap: () {
                              setDialogState(
                                () {
                                  selectedType =
                                      'expense';

                                  selectedCategoryIds
                                      .removeWhere(
                                    (id) {
                                      final category =
                                          categories.firstWhere(
                                        (item) =>
                                            item['id']
                                                .toString() ==
                                            id,
                                        orElse: () =>
                                            {},
                                      );

                                      return category[
                                              'type']
                                          ?.toString()
                                          .toLowerCase() !=
                                          'expense';
                                    },
                                  );
                                },
                              );
                            },
                            child:
                                Container(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                vertical: 12,
                              ),
                              decoration:
                                  BoxDecoration(
                                color:
                                    selectedType ==
                                            'expense'
                                        ? _red
                                        : const Color(
                                            0xFFF1F5F9,
                                          ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  12,
                                ),
                              ),
                              child:
                                  Text(
                                'Dépense',
                                textAlign:
                                    TextAlign
                                        .center,
                                style:
                                    TextStyle(
                                  color:
                                      selectedType ==
                                              'expense'
                                          ? Colors
                                              .white
                                          : _secondary,
                                  fontWeight:
                                      FontWeight
                                          .w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 10,
                        ),
                        Expanded(
                          child:
                              GestureDetector(
                            onTap: () {
                              setDialogState(
                                () {
                                  selectedType =
                                      'income';

                                  selectedCategoryIds
                                      .removeWhere(
                                    (id) {
                                      final category =
                                          categories.firstWhere(
                                        (item) =>
                                            item['id']
                                                .toString() ==
                                            id,
                                        orElse: () =>
                                            {},
                                      );

                                      return category[
                                              'type']
                                          ?.toString()
                                          .toLowerCase() !=
                                          'income';
                                    },
                                  );
                                },
                              );
                            },
                            child:
                                Container(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                vertical: 12,
                              ),
                              decoration:
                                  BoxDecoration(
                                color:
                                    selectedType ==
                                            'income'
                                        ? _green
                                        : const Color(
                                            0xFFF1F5F9,
                                          ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  12,
                                ),
                              ),
                              child:
                                  Text(
                                'Revenu',
                                textAlign:
                                    TextAlign
                                        .center,
                                style:
                                    TextStyle(
                                  color:
                                      selectedType ==
                                              'income'
                                          ? Colors
                                              .white
                                          : _secondary,
                                  fontWeight:
                                      FontWeight
                                          .w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    // ==================================================
                    // MONTANT
                    // ==================================================

                    TextField(
                      controller:
                          amountController,
                      keyboardType:
                          const TextInputType
                              .numberWithOptions(
                        decimal: true,
                      ),
                      decoration:
                          InputDecoration(
                        labelText:
                            'Montant',
                        suffixText:
                            'XAF',
                        prefixIcon:
                            const Icon(
                          Icons
                              .payments_outlined,
                        ),
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            12,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 14,
                    ),

                    // ==================================================
                    // NOTE
                    // ==================================================

                    TextField(
                      controller:
                          noteController,
                      maxLines: 3,
                      decoration:
                          InputDecoration(
                        labelText:
                            'Note',
                        hintText:
                            'Ajouter une note...',
                        prefixIcon:
                            const Icon(
                          Icons
                              .note_outlined,
                        ),
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            12,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 14,
                    ),

                    // ==================================================
                    // DATE
                    // ==================================================

                    InkWell(
                      onTap: () async {
                        final picked =
                            await showDatePicker(
                          context:
                              dialogContext,
                          initialDate:
                              selectedDate,
                          firstDate:
                              DateTime(
                            1900,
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
                                    const ColorScheme
                                        .light(
                                  primary:
                                      _blue,
                                ),
                              ),
                              child:
                                  child!,
                            );
                          },
                        );

                        if (picked ==
                            null) {
                          return;
                        }

                        setDialogState(
                          () {
                            selectedDate =
                                DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                            );
                          },
                        );
                      },
                      child:
                          Container(
                        padding:
                            const EdgeInsets
                                .all(
                          13,
                        ),
                        decoration:
                            BoxDecoration(
                          color:
                              const Color(
                            0xFFF8FAFC,
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            12,
                          ),
                          border:
                              Border.all(
                            color:
                                const Color(
                              0xFFE2E8F0,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons
                                  .calendar_today_outlined,
                              color:
                                  _blue,
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            Expanded(
                              child:
                                  Text(
                                'Date',
                                style:
                                    const TextStyle(
                                  color:
                                      _secondary,
                                ),
                              ),
                            ),
                            Text(
                              _formatDate(
                                selectedDate
                                    .toIso8601String(),
                              ),
                              style:
                                  const TextStyle(
                                color:
                                    _text,
                                fontWeight:
                                    FontWeight
                                        .w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    // ==================================================
                    // CATEGORIES
                    // ==================================================

                    Align(
                      alignment:
                          Alignment.centerLeft,
                      child:
                          const Text(
                        'Catégories',
                        style:
                            TextStyle(
                          color:
                              _text,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    if (loadingCategories)
                      const Padding(
                        padding:
                            EdgeInsets.all(
                          15,
                        ),
                        child:
                            CircularProgressIndicator(
                          color:
                              _blue,
                        ),
                      )
                    else if (filteredCategories
                        .isEmpty)
                      const Padding(
                        padding:
                            EdgeInsets
                                .symmetric(
                          vertical: 12,
                        ),
                        child:
                            Text(
                          'Aucune catégorie disponible.',
                          style:
                              TextStyle(
                            color:
                                _secondary,
                            fontSize:
                                12,
                          ),
                        ),
                      )
                    else
                      Container(
                        constraints:
                            const BoxConstraints(
                          maxHeight:
                              220,
                        ),
                        child:
                            ListView.builder(
                          shrinkWrap:
                              true,
                          itemCount:
                              filteredCategories
                                  .length,
                          itemBuilder:
                              (
                            context,
                            index,
                          ) {
                            final category =
                                filteredCategories[
                                    index];

                            final id =
                                category[
                                        'id']
                                    .toString();

                            final selected =
                                selectedCategoryIds
                                    .contains(
                              id,
                            );

                            return CheckboxListTile(
                              dense: true,
                              value:
                                  selected,
                              activeColor:
                                  _blue,
                              contentPadding:
                                  EdgeInsets
                                      .zero,
                              secondary:
                                  Container(
                                width: 35,
                                height: 35,
                                decoration:
                                    BoxDecoration(
                                  color:
                                      _blue.withValues(
                                    alpha:
                                        0.10,
                                  ),
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    9,
                                  ),
                                ),
                                child:
                                    Icon(
                                  _stringToIcon(
                                    category[
                                            'icon']
                                        ?.toString(),
                                  ),
                                  color:
                                      _blue,
                                  size: 18,
                                ),
                              ),
                              title:
                                  Text(
                                category[
                                            'name']
                                        ?.toString() ??
                                    'Catégorie',
                                style:
                                    const TextStyle(
                                  fontSize:
                                      13,
                                  fontWeight:
                                      FontWeight
                                          .w600,
                                ),
                              ),
                              onChanged:
                                  (value) {
                                setDialogState(
                                  () {
                                    if (value ==
                                        true) {
                                      selectedCategoryIds
                                          .add(
                                        id,
                                      );
                                    } else {
                                      selectedCategoryIds
                                          .remove(
                                        id,
                                      );
                                    }
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                  ],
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
                  child:
                      const Text(
                    'Annuler',
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final amountText =
                        amountController
                            .text
                            .trim()
                            .replaceAll(
                              ',',
                              '.',
                            );

                    final amount =
                        double.tryParse(
                      amountText,
                    );

                    if (amount == null ||
                        amount <= 0) {
                      ScaffoldMessenger
                          .of(
                        dialogContext,
                      ).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Veuillez entrer un montant valide.',
                          ),
                          backgroundColor:
                              _red,
                        ),
                      );
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                      true,
                    );
                  },
                  style:
                      ElevatedButton
                          .styleFrom(
                    backgroundColor:
                        _blue,
                    foregroundColor:
                        Colors.white,
                  ),
                  child:
                      const Text(
                    'Enregistrer',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    // ==========================================================
    // SI ANNULATION
    // ==========================================================

    if (result != true) {
      amountController.dispose();
      noteController.dispose();
      return;
    }

    // ==========================================================
    // RECUPERER VALEURS
    // ==========================================================

    final amountText =
        amountController.text
            .trim()
            .replaceAll(
              ',',
              '.',
            );

    final amount =
        double.tryParse(
      amountText,
    );

    final note =
        noteController.text.trim();

    amountController.dispose();
    noteController.dispose();

    if (amount == null ||
        amount <= 0) {
      _afficherMessage(
        'Montant invalide.',
        false,
      );
      return;
    }

    // ==========================================================
    // MODIFICATION SUPABASE
    // ==========================================================

    try {
      // ========================================================
      // 1. TRANSACTION
      // ========================================================

      await _supabase
          .from('transactions')
          .update({
        'amount': amount,
        'type': selectedType,
        'note': note.isEmpty
            ? null
            : note,
        'date': selectedDate
            .toIso8601String()
            .split('T')
            .first,
      })
          .eq(
            'id',
            transactionId,
          )
          .eq(
            'user_id',
            userId,
          );

      // ========================================================
      // 2. SUPPRIMER ANCIENNES ASSOCIATIONS
      // ========================================================

      await _supabase
          .from(
            'transaction_categories',
          )
          .delete()
          .eq(
            'transaction_id',
            transactionId,
          );

      // ========================================================
      // 3. AJOUTER NOUVELLES ASSOCIATIONS
      // ========================================================

      if (selectedCategoryIds
          .isNotEmpty) {
        final associations =
            selectedCategoryIds
                .map(
          (categoryId) {
            return {
              'transaction_id':
                  transactionId,
              'category_id':
                  categoryId,
            };
          },
        ).toList();

        await _supabase
            .from(
              'transaction_categories',
            )
            .insert(
              associations,
            );
      }

      // ========================================================
      // 4. ACTUALISER
      // ========================================================

      if (!mounted) return;

      _afficherMessage(
        'Transaction modifiée avec succès.',
        true,
      );

      await _chargerTransactions(
        showLoading: false,
      );
    } catch (error) {
      debugPrint(
        '===========================================',
      );

      debugPrint(
        'ERREUR MODIFICATION TRANSACTION',
      );

      debugPrint(
        error.toString(),
      );

      debugPrint(
        '===========================================',
      );

      if (!mounted) return;

      _afficherMessage(
        'Impossible de modifier la transaction.',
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

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(
          message,
          style:
              const TextStyle(
            fontWeight:
                FontWeight.w500,
          ),
        ),
        backgroundColor:
            success
                ? _green
                : _red,
        behavior:
            SnackBarBehavior.floating,
        margin:
            const EdgeInsets.all(
          16,
        ),
        shape:
            RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(
            12,
          ),
        ),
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
    final transactions =
        _getTransactionsFiltrees();

    // ==========================================================
    // TOTAL
    // ==========================================================

    double total = 0;

    for (final transaction
        in transactions) {
      total += _getAmount(
        transaction,
      );
    }

    // ==========================================================
    // INTERFACE
    // ==========================================================

    return Scaffold(
      backgroundColor:
          _background,

      body: SafeArea(
        child: Padding(
          padding:
              const EdgeInsets.fromLTRB(
            16,
            18,
            16,
            0,
          ),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              // ==================================================
              // TITRE + ACTUALISER
              // ==================================================

              Row(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .center,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Text(
                          'Transactions',
                          style:
                              TextStyle(
                            color:
                                _text,
                            fontSize:
                                25,
                            fontWeight:
                                FontWeight
                                    .bold,
                          ),
                        ),

                        SizedBox(
                          height: 5,
                        ),

                        Text(
                          'Historique de vos transactions',
                          style:
                              TextStyle(
                            color:
                                _secondary,
                            fontSize:
                                12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ==================================================
                  // BOUTON ACTUALISER
                  // ==================================================

                  IconButton(
                    tooltip:
                        'Actualiser',
                    onPressed:
                        _isRefreshing
                            ? null
                            : _actualiserTransactions,
                    icon:
                        _isRefreshing
                            ? const SizedBox(
                                width: 21,
                                height: 21,
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth:
                                      2,
                                  color:
                                      _blue,
                                ),
                              )
                            : const Icon(
                                Icons
                                    .refresh_rounded,
                                color:
                                    _blue,
                                size:
                                    27,
                              ),
                  ),
                ],
              ),

              const SizedBox(
                height: 18,
              ),

              // ==================================================
              // RECHERCHE
              // ==================================================

              TextField(
                controller:
                    _searchController,
                decoration:
                    InputDecoration(
                  hintText:
                      'Rechercher une transaction...',

                  prefixIcon:
                      const Icon(
                    Icons.search,
                    color:
                        _secondary,
                  ),

                  suffixIcon:
                      _searchController
                              .text
                              .isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController
                                    .clear();
                              },
                              icon:
                                  const Icon(
                                Icons.clear,
                              ),
                            )
                          : null,

                  filled: true,

                  fillColor:
                      Colors.white,

                  border:
                      OutlineInputBorder(
                    borderRadius:
                        BorderRadius
                            .circular(
                      13,
                    ),
                    borderSide:
                        BorderSide.none,
                  ),

                  enabledBorder:
                      OutlineInputBorder(
                    borderRadius:
                        BorderRadius
                            .circular(
                      13,
                    ),
                    borderSide:
                        const BorderSide(
                      color:
                          Color(
                        0xFFE2E8F0,
                      ),
                    ),
                  ),

                  focusedBorder:
                      OutlineInputBorder(
                    borderRadius:
                        BorderRadius
                            .circular(
                      13,
                    ),
                    borderSide:
                        const BorderSide(
                      color: _blue,
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                height: 14,
              ),

              // ==================================================
              // FILTRES
              // ==================================================

              Row(
                children: [
                  _buildFilterTab(
                    'Tout',
                    'all',
                  ),

                  const SizedBox(
                    width: 8,
                  ),

                  _buildFilterTab(
                    'Revenus',
                    'income',
                  ),

                  const SizedBox(
                    width: 8,
                  ),

                  _buildFilterTab(
                    'Dépenses',
                    'expense',
                  ),
                ],
              ),

              const SizedBox(
                height: 18,
              ),

              // ==================================================
              // LISTE
              // ==================================================

              Expanded(
                child: _isLoading
                    ? const Center(
                        child:
                            CircularProgressIndicator(
                          color:
                              _blue,
                        ),
                      )
                    : transactions
                            .isEmpty
                        ? _buildEmptyState()
                        : Column(
                            children: [
                              Expanded(
                                child:
                                    RefreshIndicator(
                                  color:
                                      _blue,
                                  onRefresh:
                                      _actualiserTransactions,
                                  child:
                                      ListView.builder(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    itemCount:
                                        transactions
                                            .length,
                                    itemBuilder:
                                        (
                                      context,
                                      index,
                                    ) {
                                      return _buildTransactionItem(
                                        transactions[
                                            index],
                                      );
                                    },
                                  ),
                                ),
                              ),

                              // ==================================
                              // TOTAL
                              // ==================================

                              Container(
                                padding:
                                    const EdgeInsets
                                        .symmetric(
                                  vertical:
                                      14,
                                  horizontal:
                                      4,
                                ),
                                decoration:
                                    const BoxDecoration(
                                  border:
                                      Border(
                                    top:
                                        BorderSide(
                                      color:
                                          Color(
                                        0xFFE2E8F0,
                                      ),
                                    ),
                                  ),
                                ),
                                child:
                                    Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment
                                          .spaceBetween,
                                  children: [
                                    Text(
                                      '${transactions.length} transaction(s)',
                                      style:
                                          const TextStyle(
                                        color:
                                            _secondary,
                                        fontSize:
                                            13,
                                        fontWeight:
                                            FontWeight
                                                .w500,
                                      ),
                                    ),

                                    Text(
                                      '${_formatAmount(total)} XAF',
                                      style:
                                          const TextStyle(
                                        color:
                                            _text,
                                        fontSize:
                                            15,
                                        fontWeight:
                                            FontWeight
                                                .bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ETAT VIDE
  // ============================================================

  Widget _buildEmptyState() {
    String message;

    if (_searchQuery.isNotEmpty) {
      message =
          'Aucune transaction trouvée.';
    } else if (_selectedFilter ==
        'income') {
      message =
          'Aucun revenu enregistré.';
    } else if (_selectedFilter ==
        'expense') {
      message =
          'Aucune dépense enregistrée.';
    } else {
      message =
          'Aucune transaction enregistrée.';
    }

    return Center(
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
                  _blue.withValues(
                alpha: 0.10,
              ),
              shape:
                  BoxShape.circle,
            ),
            child:
                const Icon(
              Icons
                  .receipt_long_outlined,
              color: _blue,
              size: 34,
            ),
          ),

          const SizedBox(
            height: 16,
          ),

          Text(
            message,
            textAlign:
                TextAlign.center,
            style:
                const TextStyle(
              color:
                  _secondary,
              fontSize: 14,
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          const Text(
            'Appuyez sur + pour ajouter une transaction.',
            textAlign:
                TextAlign.center,
            style:
                TextStyle(
              color:
                  _secondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
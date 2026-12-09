import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:money_manager/theme/app_colors.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  String _selectedFilter = 'all';

  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  bool _isLoading = true;
  bool _isRefreshing = false;

  List<Map<String, dynamic>> _transactions = [];

  static const Color _blue = Color(0xFF3B82F6);
  static const Color _green = Color(0xFF10B981);
  static const Color _red = Color(0xFFEF4444);

  AppColors get _c => AppColors.of(context);

  @override
  void initState() {
    super.initState();

    _searchController.addListener(_onSearchChanged);

    _chargerTransactions();
  }

  void _onSearchChanged() {
    if (!mounted) return;

    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);

    _searchController.dispose();

    super.dispose();
  }

  String? get _userId {
    return _supabase.auth.currentUser?.id;
  }

  Future<void> _actualiserTransactions() async {
    if (_isRefreshing) return;

    if (mounted) {
      setState(() {
        _isRefreshing = true;
      });
    }

    await _chargerTransactions(showLoading: false);

    if (!mounted) return;

    setState(() {
      _isRefreshing = false;
    });
  }

  Future<void> _chargerTransactions({bool showLoading = true}) async {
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
      final response = await _supabase
          .from('transactions')
          .select('id, user_id, amount, type, note, date, created_at')
          .eq('user_id', userId)
          .order('date', ascending: false)
          .order('created_at', ascending: false);

      final List<Map<String, dynamic>> transactions =
          List<Map<String, dynamic>>.from(response);

      debugPrint('TRANSACTIONS RECUPEREES : ${transactions.length}');

      if (transactions.isEmpty) {
        if (!mounted) return;

        setState(() {
          _transactions = [];
          _isLoading = false;
        });

        return;
      }

      final List<String> transactionIds = transactions
          .map((transaction) => transaction['id']?.toString())
          .where((id) => id != null && id.isNotEmpty)
          .cast<String>()
          .toList();

      final categoriesResponse = await _supabase
          .from('categories')
          .select('id, user_id, name, icon, type')
          .eq('user_id', userId);

      final List<Map<String, dynamic>> categories =
          List<Map<String, dynamic>>.from(categoriesResponse);

      final Map<String, Map<String, dynamic>> categoriesMap = {};

      for (final category in categories) {
        final categoryId = category['id']?.toString();

        if (categoryId == null || categoryId.isEmpty) {
          continue;
        }

        categoriesMap[categoryId] = Map<String, dynamic>.from(category);
      }

      final List<Map<String, dynamic>> associations = [];

      if (transactionIds.isNotEmpty) {
        try {
          final associationsResponse = await _supabase
              .from('transaction_categories')
              .select('transaction_id, category_id')
              .inFilter('transaction_id', transactionIds);

          associations.addAll(
            List<Map<String, dynamic>>.from(associationsResponse),
          );
        } catch (e) {
          debugPrint('Erreur associations catégories : $e');
        }
      }

      final Map<String, List<Map<String, dynamic>>> categoriesParTransaction =
          {};

      for (final association in associations) {
        final transactionId = association['transaction_id']?.toString();

        final categoryId = association['category_id']?.toString();

        if (transactionId == null ||
            transactionId.isEmpty ||
            categoryId == null ||
            categoryId.isEmpty) {
          continue;
        }

        final category = categoriesMap[categoryId];

        if (category == null) {
          continue;
        }

        categoriesParTransaction
            .putIfAbsent(transactionId, () => [])
            .add(Map<String, dynamic>.from(category));
      }

      for (final transaction in transactions) {
        final transactionId = transaction['id']?.toString();

        if (transactionId == null || transactionId.isEmpty) {
          transaction['categories'] = <Map<String, dynamic>>[];

          continue;
        }

        transaction['categories'] =
            categoriesParTransaction[transactionId] ??
                <Map<String, dynamic>>[];
      }

      transactions.sort(
        (a, b) => _getTransactionDateTime(b).compareTo(
          _getTransactionDateTime(a),
        ),
      );

      if (!mounted) return;

      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('ERREUR CHARGEMENT TRANSACTIONS');

      debugPrint(error.toString());

      debugPrint(stackTrace.toString());

      if (!mounted) return;

      setState(() {
        _transactions = [];
        _isLoading = false;
      });

      _afficherMessage('Impossible de charger les transactions.', false);
    }
  }

  DateTime _getTransactionDateTime(Map<String, dynamic> transaction) {
    final dateValue = transaction['date']?.toString();

    if (dateValue != null && dateValue.isNotEmpty) {
      final parsed = DateTime.tryParse(dateValue);

      if (parsed != null) {
        return parsed;
      }
    }

    final createdAt = transaction['created_at']?.toString();

    if (createdAt != null && createdAt.isNotEmpty) {
      final parsed = DateTime.tryParse(createdAt);

      if (parsed != null) {
        return parsed;
      }
    }

    return DateTime(1970);
  }

  String _normalizeType(Map<String, dynamic> transaction) {
    final type = transaction['type']?.toString().trim().toLowerCase() ?? '';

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

  List<Map<String, dynamic>> _getTransactionsFiltrees() {
    var result = List<Map<String, dynamic>>.from(_transactions);

    if (_selectedFilter != 'all') {
      result = result
          .where((transaction) => _normalizeType(transaction) == _selectedFilter)
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      result = result.where((transaction) {
        final note = transaction['note']?.toString().toLowerCase() ?? '';

        final categories = _getCategories(transaction);

        final categoriesText = categories
            .map((category) => category['name']?.toString().toLowerCase() ?? '')
            .join(' ');

        final amount = transaction['amount']?.toString().toLowerCase() ?? '';

        final type = transaction['type']?.toString().toLowerCase() ?? '';

        final date = transaction['date']?.toString().toLowerCase() ?? '';

        return note.contains(_searchQuery) ||
            categoriesText.contains(_searchQuery) ||
            amount.contains(_searchQuery) ||
            type.contains(_searchQuery) ||
            date.contains(_searchQuery);
      }).toList();
    }

    result.sort(
      (a, b) => _getTransactionDateTime(b).compareTo(
        _getTransactionDateTime(a),
      ),
    );

    return result;
  }

  List<Map<String, dynamic>> _getCategories(Map<String, dynamic> transaction) {
    final value = transaction['categories'];

    if (value is! List) {
      return [];
    }

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  IconData _stringToIcon(String? icon) {
    switch (icon?.toLowerCase().trim()) {
      case 'shopping_cart':
        return Icons.shopping_cart_outlined;
      case 'restaurant':
        return Icons.restaurant_outlined;
      case 'fastfood':
        return Icons.fastfood_outlined;
      case 'home':
        return Icons.home_outlined;
      case 'directions_car':
        return Icons.directions_car_outlined;
      case 'local_gas_station':
        return Icons.local_gas_station_outlined;
      case 'school':
        return Icons.school_outlined;
      case 'medical_services':
        return Icons.medical_services_outlined;
      case 'phone':
        return Icons.phone_outlined;
      case 'wifi':
        return Icons.wifi_outlined;
      case 'sports_soccer':
        return Icons.sports_soccer_outlined;
      case 'movie':
        return Icons.movie_outlined;
      case 'flight':
        return Icons.flight_outlined;
      case 'work':
        return Icons.work_outline;
      case 'payments':
        return Icons.payments_outlined;
      case 'account_balance':
        return Icons.account_balance_outlined;
      case 'card_giftcard':
        return Icons.card_giftcard_outlined;
      case 'receipt_long':
        return Icons.receipt_long_outlined;
      case 'shopping_bag':
        return Icons.shopping_bag_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  double _getAmount(Map<String, dynamic> transaction) {
    final value = transaction['amount'];

    if (value == null) {
      return 0;
    }

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value.toString().replaceAll(',', '.')) ?? 0;
  }

  String _formatAmount(double amount) {
    return amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => ' ',
        );
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) {
      return '';
    }

    try {
      final date = DateTime.parse(dateString).toLocal();

      final day = date.day.toString().padLeft(2, '0');

      final month = date.month.toString().padLeft(2, '0');

      return '$day/$month/${date.year}';
    } catch (_) {
      return dateString;
    }
  }

  String _getCategoriesText(Map<String, dynamic> transaction) {
    final categories = _getCategories(transaction);

    if (categories.isEmpty) {
      return 'Sans catégorie';
    }

    final names = <String>[];

    for (final category in categories) {
      final name = category['name']?.toString();

      if (name != null && name.trim().isNotEmpty) {
        names.add(name);
      }
    }

    if (names.isEmpty) {
      return 'Sans catégorie';
    }

    return names.join(', ');
  }

  Widget _buildFilterTab(String label, String value) {
    final selected = _selectedFilter == value;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = value;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? _blue : _c.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? _blue : _c.border),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : _c.muted,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionItem(Map<String, dynamic> transaction) {
    final type = _normalizeType(transaction);

    final isIncome = type == 'income';

    final amount = _getAmount(transaction);

    final note = transaction['note']?.toString().trim() ?? '';

    final title = note.isEmpty ? (isIncome ? 'Revenu' : 'Dépense') : note;

    final categories = _getCategories(transaction);

    IconData icon =
        isIncome ? Icons.arrow_downward_rounded : Icons.category_outlined;

    if (categories.isNotEmpty) {
      icon = _stringToIcon(categories.first['icon']?.toString());
    }

    final color = isIncome ? _green : _red;

    final prefix = isIncome ? '+' : '-';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: _c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: _c.border),
      ),
      child: InkWell(
        onTap: () {
          _ouvrirDetailTransaction(transaction);
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _c.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _getCategoriesText(transaction),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _c.muted, fontSize: 11),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatDate(transaction['date']?.toString()),
                      style: TextStyle(color: _c.muted, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$prefix${_formatAmount(amount)} XAF',
                    style: TextStyle(
                      color: color,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  SizedBox(
                    height: 30,
                    width: 30,
                    child: PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      color: _c.card,
                      icon: Icon(Icons.more_vert, size: 20, color: _c.muted),
                      onSelected: (value) {
                        if (value == 'edit') {
                          Future.delayed(const Duration(milliseconds: 120), () {
                            if (!mounted) {
                              return;
                            }

                            _modifierTransaction(transaction);
                          });
                        }

                        if (value == 'delete') {
                          Future.delayed(const Duration(milliseconds: 120), () {
                            if (!mounted) {
                              return;
                            }

                            _confirmerSuppression(transaction);
                          });
                        }
                      },
                      itemBuilder: (context) {
                        return [
                          PopupMenuItem<String>(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 19,
                                  color: _c.text,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Modifier',
                                  style: TextStyle(color: _c.text),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuItem<String>(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  color: _red,
                                  size: 19,
                                ),
                                SizedBox(width: 8),
                                Text('Supprimer', style: TextStyle(color: _red)),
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

  Future<void> _modifierTransaction(Map<String, dynamic> transaction) async {
    final userId = _userId;

    final transactionId = transaction['id']?.toString();

    if (userId == null || transactionId == null || transactionId.isEmpty) {
      _afficherMessage('Transaction invalide.', false);

      return;
    }

    final amountController = TextEditingController(
      text: _getAmount(transaction).toStringAsFixed(0),
    );

    final noteController = TextEditingController(
      text: transaction['note']?.toString() ?? '',
    );

    String selectedType = _normalizeType(transaction);

    if (selectedType != 'income' && selectedType != 'expense') {
      selectedType = 'expense';
    }

    DateTime selectedDate = _getTransactionDateTime(transaction);

    List<Map<String, dynamic>> categories = [];

    final selectedCategoryIds = <String>{};

    try {
      final response = await _supabase
          .from('categories')
          .select('id, user_id, name, icon, type')
          .eq('user_id', userId)
          .order('name', ascending: true);

      categories = List<Map<String, dynamic>>.from(response);

      final currentCategories = _getCategories(transaction);

      for (final category in currentCategories) {
        final id = category['id']?.toString();

        if (id != null && id.isNotEmpty) {
          selectedCategoryIds.add(id);
        }
      }
    } catch (e) {
      debugPrint('Erreur récupération catégories modification : $e');
    }

    if (!mounted) {
      amountController.dispose();
      noteController.dispose();
      return;
    }

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _EditTransactionDialog(
          amountController: amountController,
          noteController: noteController,
          initialType: selectedType,
          initialDate: selectedDate,
          categories: categories,
          selectedCategoryIds: selectedCategoryIds,
          onSave: (newType, newDate, selectedIds) async {
            final amountText =
                amountController.text.trim().replaceAll(',', '.');

            final amount = double.tryParse(amountText);

            if (amount == null || amount <= 0) {
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                const SnackBar(
                  content: Text('Veuillez entrer un montant valide.'),
                  backgroundColor: _red,
                ),
              );

              return false;
            }

            try {
              await _supabase
                  .from('transactions')
                  .update({
                    'amount': amount,
                    'type': newType,
                    'note': noteController.text.trim().isEmpty
                        ? null
                        : noteController.text.trim(),
                    'date':
                        '${newDate.year.toString().padLeft(4, '0')}-'
                        '${newDate.month.toString().padLeft(2, '0')}-'
                        '${newDate.day.toString().padLeft(2, '0')}',
                  })
                  .eq('id', transactionId)
                  .eq('user_id', userId);

              await _supabase
                  .from('transaction_categories')
                  .delete()
                  .eq('transaction_id', transactionId);

              if (selectedIds.isNotEmpty) {
                final associations = selectedIds
                    .map(
                      (categoryId) => {
                        'transaction_id': transactionId,
                        'category_id': categoryId,
                      },
                    )
                    .toList();

                await _supabase
                    .from('transaction_categories')
                    .insert(associations);
              }

              return true;
            } catch (e) {
              debugPrint('ERREUR MODIFICATION TRANSACTION : $e');

              return false;
            }
          },
        );
      },
    );

    amountController.dispose();
    noteController.dispose();

    if (result == true) {
      _afficherMessage('Transaction modifiée avec succès.', true);

      await _chargerTransactions(showLoading: false);
    } else if (result == false) {
      _afficherMessage('Impossible de modifier la transaction.', false);
    }
  }

  void _ouvrirDetailTransaction(Map<String, dynamic> transaction) {
    final type = _normalizeType(transaction);

    final isIncome = type == 'income';

    final amount = _getAmount(transaction);

    final note = transaction['note']?.toString().trim() ?? '';

    final categories = _getCategories(transaction);

    final categoriesText = _getCategoriesText(transaction);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return SafeArea(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 520),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _c.card,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _c.border,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Détail',
                      style: TextStyle(
                        color: _c.text,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                      },
                      icon: Icon(Icons.close, color: _c.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isIncome
                          ? const [_green, Color(0xFF059669)]
                          : const [_red, Color(0xFFDC2626)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Text(
                        isIncome ? 'REVENU' : 'DÉPENSE',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${isIncome ? '+' : '-'}${_formatAmount(amount)} XAF',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _buildDetailRow(
                  'Date',
                  _formatDate(transaction['date']?.toString()),
                ),
                _buildDetailRow('Catégories', categoriesText),
                _buildDetailRow('Type', isIncome ? 'Revenu' : 'Dépense'),
                if (note.isNotEmpty) _buildDetailRow('Note', note),
                const SizedBox(height: 12),
                if (categories.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: categories.map((category) {
                      return Chip(
                        avatar: Icon(
                          _stringToIcon(category['icon']?.toString()),
                          size: 17,
                        ),
                        label: Text(
                          category['name']?.toString() ?? 'Catégorie',
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext);

                          Future.delayed(const Duration(milliseconds: 120), () {
                            if (!mounted) {
                              return;
                            }

                            _modifierTransaction(transaction);
                          });
                        },
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Modifier'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _blue,
                          side: const BorderSide(color: _blue),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext);

                          Future.delayed(const Duration(milliseconds: 120), () {
                            if (!mounted) {
                              return;
                            }

                            _confirmerSuppression(transaction);
                          });
                        },
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Supprimer'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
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

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(color: _c.muted, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: _c.text,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmerSuppression(Map<String, dynamic> transaction) async {
    final amount = _getAmount(transaction);

    final type = _normalizeType(transaction);

    final isIncome = type == 'income';

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _c.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            'Supprimer la transaction ?',
            style: TextStyle(fontWeight: FontWeight.bold, color: _c.text),
          ),
          content: Text(
            'Êtes-vous sûr de vouloir '
            'supprimer cette transaction de '
            '${isIncome ? '+' : '-'}'
            '${_formatAmount(amount)} XAF ?',
            style: TextStyle(color: _c.muted),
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
              style: ElevatedButton.styleFrom(
                backgroundColor: _red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );

    if (confirmation != true) {
      return;
    }

    await _supprimerTransaction(transaction);
  }

  Future<void> _supprimerTransaction(Map<String, dynamic> transaction) async {
    final userId = _userId;

    final transactionId = transaction['id']?.toString();

    if (userId == null || transactionId == null || transactionId.isEmpty) {
      _afficherMessage('Impossible de supprimer cette transaction.', false);

      return;
    }

    try {
      await _supabase
          .from('transaction_categories')
          .delete()
          .eq('transaction_id', transactionId);

      await _supabase
          .from('transactions')
          .delete()
          .eq('id', transactionId)
          .eq('user_id', userId);

      if (!mounted) return;

      _afficherMessage('Transaction supprimée avec succès.', true);

      await _chargerTransactions(showLoading: false);
    } catch (error) {
      debugPrint('ERREUR SUPPRESSION : $error');

      if (!mounted) return;

      _afficherMessage('Impossible de supprimer la transaction.', false);
    }
  }

  void _afficherMessage(String message, bool success) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        backgroundColor: success ? _green : _red,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactions = _getTransactionsFiltrees();

    double total = 0;

    for (final transaction in transactions) {
      total += _getAmount(transaction);
    }

    return Scaffold(
      backgroundColor: _c.pageBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Transactions',
                          style: TextStyle(
                            color: _c.text,
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Historique de vos transactions',
                          style: TextStyle(color: _c.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualiser',
                    onPressed: _isRefreshing ? null : _actualiserTransactions,
                    icon: _isRefreshing
                        ? const SizedBox(
                            width: 21,
                            height: 21,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _blue,
                            ),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            color: _blue,
                            size: 27,
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _searchController,
                style: TextStyle(color: _c.text),
                decoration: InputDecoration(
                  hintText: 'Rechercher une transaction...',
                  hintStyle: TextStyle(color: _c.muted),
                  prefixIcon: Icon(Icons.search, color: _c.muted),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                          },
                          icon: Icon(Icons.clear, color: _c.muted),
                        )
                      : null,
                  filled: true,
                  fillColor: _c.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: BorderSide(color: _c.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: _blue, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _buildFilterTab('Tout', 'all'),
                  const SizedBox(width: 8),
                  _buildFilterTab('Revenus', 'income'),
                  const SizedBox(width: 8),
                  _buildFilterTab('Dépenses', 'expense'),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: _blue),
                      )
                    : transactions.isEmpty
                        ? _buildEmptyState()
                        : Column(
                            children: [
                              Expanded(
                                child: RefreshIndicator(
                                  color: _blue,
                                  onRefresh: _actualiserTransactions,
                                  child: ListView.builder(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    itemCount: transactions.length,
                                    itemBuilder: (context, index) {
                                      return _buildTransactionItem(
                                        transactions[index],
                                      );
                                    },
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(color: _c.border),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${transactions.length} transaction(s)',
                                      style: TextStyle(
                                        color: _c.muted,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      '${_formatAmount(total)} XAF',
                                      style: TextStyle(
                                        color: _c.text,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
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

  Widget _buildEmptyState() {
    String message;

    if (_searchQuery.isNotEmpty) {
      message = 'Aucune transaction trouvée.';
    } else if (_selectedFilter == 'income') {
      message = 'Aucun revenu enregistré.';
    } else if (_selectedFilter == 'expense') {
      message = 'Aucune dépense enregistrée.';
    } else {
      message = 'Aucune transaction enregistrée.';
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: _blue.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: _blue,
              size: 34,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: _c.muted, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            'Appuyez sur + pour ajouter une transaction.',
            textAlign: TextAlign.center,
            style: TextStyle(color: _c.muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _EditTransactionDialog extends StatefulWidget {
  final TextEditingController amountController;

  final TextEditingController noteController;

  final String initialType;

  final DateTime initialDate;

  final List<Map<String, dynamic>> categories;

  final Set<String> selectedCategoryIds;

  final Future<bool> Function(
    String type,
    DateTime date,
    Set<String> categoryIds,
  ) onSave;

  const _EditTransactionDialog({
    required this.amountController,
    required this.noteController,
    required this.initialType,
    required this.initialDate,
    required this.categories,
    required this.selectedCategoryIds,
    required this.onSave,
  });

  @override
  State<_EditTransactionDialog> createState() =>
      _EditTransactionDialogState();
}

class _EditTransactionDialogState extends State<_EditTransactionDialog> {
  late String _type;

  late DateTime _date;

  late Set<String> _selectedCategories;

  bool _isSaving = false;

  static const Color _blue = Color(0xFF3B82F6);
  static const Color _green = Color(0xFF10B981);
  static const Color _red = Color(0xFFEF4444);

  AppColors get _c => AppColors.of(context);

  @override
  void initState() {
    super.initState();

    _type = widget.initialType;

    _date = widget.initialDate;

    _selectedCategories = Set<String>.from(widget.selectedCategoryIds);
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  IconData _stringToIcon(String? icon) {
    switch (icon?.toLowerCase().trim()) {
      case 'shopping_cart':
        return Icons.shopping_cart_outlined;
      case 'restaurant':
        return Icons.restaurant_outlined;
      case 'fastfood':
        return Icons.fastfood_outlined;
      case 'home':
        return Icons.home_outlined;
      case 'directions_car':
        return Icons.directions_car_outlined;
      case 'local_gas_station':
        return Icons.local_gas_station_outlined;
      case 'school':
        return Icons.school_outlined;
      case 'medical_services':
        return Icons.medical_services_outlined;
      case 'phone':
        return Icons.phone_outlined;
      case 'wifi':
        return Icons.wifi_outlined;
      case 'movie':
        return Icons.movie_outlined;
      case 'flight':
        return Icons.flight_outlined;
      case 'work':
        return Icons.work_outline;
      case 'payments':
        return Icons.payments_outlined;
      case 'account_balance':
        return Icons.account_balance_outlined;
      case 'shopping_bag':
        return Icons.shopping_bag_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  Future<void> _save() async {
    if (_isSaving) {
      return;
    }

    final amountText =
        widget.amountController.text.trim().replaceAll(',', '.');

    final amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez entrer un montant valide.'),
          backgroundColor: _red,
        ),
      );

      return;
    }

    setState(() {
      _isSaving = true;
    });

    final success = await widget.onSave(_type, _date, _selectedCategories);

    if (!mounted) {
      return;
    }

    if (success) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de modifier la transaction.'),
          backgroundColor: _red,
        ),
      );
    }
  }

  void _changeType(String type) {
    setState(() {
      _type = type;

      _selectedCategories.removeWhere((id) {
        final category = widget.categories
            .where((item) => item['id']?.toString() == id)
            .toList();

        if (category.isEmpty) {
          return true;
        }

        final categoryType =
            category.first['type']?.toString().toLowerCase().trim();

        return categoryType != type;
      });
    });
  }

  Widget _typeButton(String label, String type, Color color) {
    final selected = _type == type;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          _changeType(type);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? color : _c.chip,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : _c.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredCategories = widget.categories.where((category) {
      final categoryType =
          category['type']?.toString().toLowerCase().trim();

      return categoryType == _type;
    }).toList();

    return AlertDialog(
      backgroundColor: _c.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Modifier la transaction',
        style: TextStyle(fontWeight: FontWeight.bold, color: _c.text),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _typeButton('Dépense', 'expense', _red),
                  const SizedBox(width: 10),
                  _typeButton('Revenu', 'income', _green),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: widget.amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: TextStyle(color: _c.text),
                decoration: InputDecoration(
                  labelText: 'Montant',
                  suffixText: 'XAF',
                  prefixIcon: const Icon(Icons.payments_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: widget.noteController,
                maxLines: 3,
                style: TextStyle(color: _c.text),
                decoration: InputDecoration(
                  labelText: 'Note',
                  hintText: 'Ajouter une note...',
                  prefixIcon: const Icon(Icons.note_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              InkWell(
                onTap: () async {
                  final selected = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2100),
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: _c.dark
                              ? const ColorScheme.dark(primary: _blue)
                              : const ColorScheme.light(primary: _blue),
                        ),
                        child: child!,
                      );
                    },
                  );

                  if (selected == null) {
                    return;
                  }

                  setState(() {
                    _date = DateTime(
                      selected.year,
                      selected.month,
                      selected.day,
                    );
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: _c.input,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _c.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, color: _blue),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('Date', style: TextStyle(color: _c.muted)),
                      ),
                      Text(
                        _formatDate(_date),
                        style: TextStyle(
                          color: _c.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Catégories',
                style: TextStyle(
                  color: _c.text,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              if (filteredCategories.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Aucune catégorie disponible.',
                    style: TextStyle(color: _c.muted, fontSize: 12),
                  ),
                )
              else
                Container(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: filteredCategories.length,
                    itemBuilder: (context, index) {
                      final category = filteredCategories[index];

                      final id = category['id']?.toString();

                      if (id == null) {
                        return const SizedBox();
                      }

                      final isSelected = _selectedCategories.contains(id);

                      return CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        value: isSelected,
                        activeColor: _blue,
                        secondary: Container(
                          width: 35,
                          height: 35,
                          decoration: BoxDecoration(
                            color: _blue.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            _stringToIcon(category['icon']?.toString()),
                            color: _blue,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          category['name']?.toString() ?? 'Catégorie',
                          style: TextStyle(
                            color: _c.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selectedCategories.add(id);
                            } else {
                              _selectedCategories.remove(id);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving
              ? null
              : () {
                  Navigator.pop(context, null);
                },
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: _blue,
            foregroundColor: Colors.white,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Enregistrer'),
        ),
      ],
    );
  }
}
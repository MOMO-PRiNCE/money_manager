import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddTransactionScreen extends StatefulWidget {
  final String initialType;

  const AddTransactionScreen({
    super.key,
    this.initialType = 'expense',
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _categorySearchController =
      TextEditingController();

  late String _transactionType;

  bool _isLoading = false;
  bool _isLoadingCategories = true;
  bool _isLoadingSolde = true;
  bool _darkMode = false;

  double? _solde;

  DateTime _selectedDate = DateTime.now();

  List<Map<String, dynamic>> _categories = [];

  final Set<String> _selectedCategoryIds = {};

  static const Color _blue = Color(0xFF3B82F6);
  static const Color _blueDark = Color(0xFF2563EB);

  static const Color _green = Color(0xFF10B981);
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

  Color get _backgroundColor => _darkMode ? _darkBackground : _lightBackground;

  Color get _cardColor => _darkMode ? _darkCard : _lightCard;

  Color get _textColor => _darkMode ? _darkText : _lightText;

  Color get _secondaryTextColor =>
      _darkMode ? _darkSecondary : _lightSecondary;

  Color get _borderColor => _darkMode ? _darkBorder : _lightBorder;

  Color get _inputColor =>
      _darkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

  Color get _chipColor =>
      _darkMode ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

  final List<IconData> _categoryIcons = [
    Icons.home_outlined,
    Icons.restaurant_outlined,
    Icons.directions_car_outlined,
    Icons.medical_services_outlined,
    Icons.sports_soccer_outlined,
    Icons.card_giftcard_outlined,
    Icons.shopping_cart_outlined,
    Icons.school_outlined,
    Icons.receipt_long_outlined,
    Icons.wifi_outlined,
    Icons.phone_outlined,
    Icons.movie_outlined,
    Icons.flight_outlined,
    Icons.work_outline,
    Icons.payments_outlined,
    Icons.account_balance_outlined,
    Icons.shopping_bag_outlined,
    Icons.fastfood_outlined,
    Icons.local_gas_station_outlined,
    Icons.category_outlined,
  ];

  @override
  void initState() {
    super.initState();

    _transactionType = widget.initialType == 'income' ? 'income' : 'expense';

    _initialiser();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _categorySearchController.dispose();

    super.dispose();
  }

  User? get _currentUser => _supabase.auth.currentUser;

  Future<void> _initialiser() async {
    await _chargerPreferences();

    await Future.wait([
      _chargerCategories(),
      _chargerSolde(),
    ]);
  }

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

  bool _typeEstDepense(String type) {
    return type == 'expense' ||
        type == 'expenses' ||
        type == 'depense' ||
        type == 'dépense';
  }

  bool _typeEstRevenu(String type) {
    return type == 'income' || type == 'incomes' || type == 'revenu';
  }

  Future<double?> _calculerSolde() async {
    final user = _currentUser;

    if (user == null) return null;

    try {
      double revenus = 0;
      double depenses = 0;

      const int taillePage = 1000;
      int debut = 0;

      while (true) {
        final page = await _supabase
            .from('transactions')
            .select('amount, type')
            .eq('user_id', user.id)
            .order('id')
            .range(debut, debut + taillePage - 1);

        for (final item in page) {
          final amount = double.tryParse(
                item['amount']?.toString() ?? '0',
              ) ??
              0;

          final type = item['type']?.toString().toLowerCase().trim() ?? '';

          if (_typeEstRevenu(type)) {
            revenus += amount.abs();
          } else if (_typeEstDepense(type)) {
            depenses += amount.abs();
          }
        }

        if (page.length < taillePage) break;

        debut += taillePage;
      }

      return revenus - depenses;
    } catch (error) {
      debugPrint(
        'ERREUR CALCUL SOLDE : $error',
      );

      return null;
    }
  }

  Future<void> _chargerSolde() async {
    if (mounted) {
      setState(() {
        _isLoadingSolde = true;
      });
    }

    final solde = await _calculerSolde();

    if (!mounted) return;

    setState(() {
      _solde = solde;
      _isLoadingSolde = false;
    });
  }

  double? get _montantSaisi {
    return double.tryParse(
      _amountController.text.trim().replaceAll(' ', '').replaceAll(',', '.'),
    );
  }

  bool get _soldeInsuffisant {
    final solde = _solde;
    final montant = _montantSaisi;

    if (_transactionType != 'expense') return false;
    if (solde == null || montant == null) return false;

    return montant > solde;
  }

  List<Map<String, dynamic>> get _filteredCategories {
    final recherche = _categorySearchController.text.trim().toLowerCase();

    if (recherche.isEmpty) {
      return _categories;
    }

    return _categories.where((category) {
      final name = category['name']?.toString().toLowerCase() ?? '';

      return name.contains(recherche);
    }).toList();
  }

  Future<void> _chargerCategories() async {
    final user = _currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isLoadingCategories = false;
      });

      _afficherMessage(
        'Vous devez être connecté.',
        false,
      );

      return;
    }

    try {
      if (mounted) {
        setState(() {
          _isLoadingCategories = true;
        });
      }

      final response = await _supabase
          .from('categories')
          .select(
            'id, user_id, name, icon, type, created_at',
          )
          .eq('user_id', user.id)
          .eq('type', _transactionType)
          .order('name');

      if (!mounted) return;

      setState(() {
        _categories = List<Map<String, dynamic>>.from(
          response,
        );

        _isLoadingCategories = false;

        _selectedCategoryIds.removeWhere(
          (id) => !_categories.any(
            (category) => category['id'].toString() == id,
          ),
        );
      });
    } catch (error) {
      debugPrint(
        'ERREUR CHARGEMENT CATEGORIES : $error',
      );

      if (!mounted) return;

      setState(() {
        _isLoadingCategories = false;
      });

      _afficherMessage(
        'Impossible de charger les catégories.',
        false,
      );
    }
  }

  Future<void> _changerType(String type) async {
    if (_transactionType == type) {
      return;
    }

    setState(() {
      _transactionType = type;
      _selectedCategoryIds.clear();
      _categorySearchController.clear();
    });

    await _chargerCategories();
  }

  void _selectionnerCategorie(
    String categoryId,
  ) {
    setState(() {
      if (_selectedCategoryIds.contains(categoryId)) {
        _selectedCategoryIds.remove(categoryId);
      } else {
        _selectedCategoryIds.add(categoryId);
      }
    });
  }

  Future<void> _creerCategorie() async {
    final result = await _afficherDialogueCategorie();

    if (result == null) {
      return;
    }

    final nom = result['name'] as String;
    final icon = result['icon'] as IconData;

    final user = _currentUser;

    if (user == null) {
      _afficherMessage(
        'Vous devez être connecté.',
        false,
      );
      return;
    }

    try {
      final existing = await _supabase
          .from('categories')
          .select('id, name')
          .eq('user_id', user.id)
          .eq('type', _transactionType)
          .ilike('name', nom);

      if (existing.isNotEmpty) {
        _afficherMessage(
          'Cette catégorie existe déjà.',
          false,
        );
        return;
      }

      final response = await _supabase
          .from('categories')
          .insert({
            'user_id': user.id,
            'name': nom,
            'icon': _iconToString(icon),
            'type': _transactionType,
          })
          .select()
          .single();

      if (!mounted) return;

      final nouvelleCategorie = Map<String, dynamic>.from(response);

      setState(() {
        _categories.add(nouvelleCategorie);

        _categories.sort(
          (a, b) => a['name'].toString().toLowerCase().compareTo(
                b['name'].toString().toLowerCase(),
              ),
        );

        _selectedCategoryIds.add(nouvelleCategorie['id'].toString());

        _categorySearchController.clear();
      });

      _afficherMessage(
        'Catégorie créée avec succès.',
        true,
      );
    } catch (error) {
      debugPrint(
        'ERREUR CREATION CATEGORIE : $error',
      );

      _afficherMessage(
        'Impossible de créer la catégorie.',
        false,
      );
    }
  }

  Future<void> _modifierCategorie(
    Map<String, dynamic> category,
  ) async {
    final result = await _afficherDialogueCategorie(
      category: category,
    );

    if (result == null) {
      return;
    }

    final user = _currentUser;

    if (user == null) {
      _afficherMessage(
        'Vous devez être connecté.',
        false,
      );
      return;
    }

    final categoryId = category['id'].toString();

    final nom = result['name'] as String;
    final icon = result['icon'] as IconData;

    try {
      final existing = await _supabase
          .from('categories')
          .select('id, name')
          .eq('user_id', user.id)
          .eq('type', _transactionType)
          .ilike('name', nom);

      final doublon = existing.any(
        (item) => item['id'].toString() != categoryId,
      );

      if (doublon) {
        _afficherMessage(
          'Cette catégorie existe déjà.',
          false,
        );
        return;
      }

      await _supabase
          .from('categories')
          .update({
            'name': nom,
            'icon': _iconToString(icon),
          })
          .eq('id', categoryId)
          .eq('user_id', user.id);

      await _chargerCategories();

      if (!mounted) return;

      _afficherMessage(
        'Catégorie modifiée avec succès.',
        true,
      );
    } catch (error) {
      debugPrint(
        'ERREUR MODIFICATION CATEGORIE : $error',
      );

      _afficherMessage(
        'Impossible de modifier la catégorie.',
        false,
      );
    }
  }

  Future<void> _supprimerCategorie(
    Map<String, dynamic> category,
  ) async {
    final user = _currentUser;

    if (user == null) {
      _afficherMessage(
        'Vous devez être connecté.',
        false,
      );
      return;
    }

    final categoryId = category['id'].toString();

    final categoryName = category['name']?.toString() ?? 'cette catégorie';

    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: _red,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Supprimer la catégorie ?',
                  style: TextStyle(
                    color: _textColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Êtes-vous sûr de vouloir supprimer '
            'la catégorie « $categoryName » ?',
            style: TextStyle(
              color: _secondaryTextColor,
              height: 1.4,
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
              child: Text(
                'Annuler',
                style: TextStyle(
                  color: _secondaryTextColor,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _red,
                foregroundColor: Colors.white,
              ),
              child: const Text(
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

    try {
      final used = await _supabase
          .from('transaction_categories')
          .select('transaction_id')
          .eq(
            'category_id',
            categoryId,
          )
          .limit(1);

      if (used.isNotEmpty) {
        if (!mounted) return;

        await showDialog(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              backgroundColor: _cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  20,
                ),
              ),
              title: Row(
                children: [
                  const Icon(
                    Icons.block_rounded,
                    color: _red,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Suppression impossible',
                      style: TextStyle(
                        color: _textColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: Text(
                'La catégorie « $categoryName » '
                'est déjà utilisée par une ou plusieurs '
                'transactions.\n\n'
                'Elle ne peut pas être supprimée '
                'tant qu’elle est utilisée.',
                style: TextStyle(
                  color: _secondaryTextColor,
                  height: 1.5,
                ),
              ),
              actions: [
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text(
                    'Compris',
                  ),
                ),
              ],
            );
          },
        );

        return;
      }

      await _supabase
          .from('categories')
          .delete()
          .eq('id', categoryId)
          .eq('user_id', user.id);

      if (!mounted) return;

      setState(() {
        _categories.removeWhere(
          (item) => item['id'].toString() == categoryId,
        );

        _selectedCategoryIds.remove(categoryId);
      });

      _afficherMessage(
        'Catégorie supprimée.',
        true,
      );
    } catch (error) {
      debugPrint(
        'ERREUR SUPPRESSION CATEGORIE : $error',
      );

      _afficherMessage(
        'Impossible de supprimer la catégorie.',
        false,
      );
    }
  }

  InputDecoration _champDecoration({
    String? label,
    String? hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
    double radius = 14,
  }) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: _secondaryTextColor,
      ),
      hintText: hint,
      hintStyle: TextStyle(
        color: _secondaryTextColor,
        fontSize: 13,
      ),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _inputColor,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(
          color: _borderColor,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(
          color: _borderColor,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: const BorderSide(
          color: _blue,
          width: 2,
        ),
      ),
    );
  }

  Future<Map<String, dynamic>?> _afficherDialogueCategorie({
    Map<String, dynamic>? category,
  }) async {
    final controller = TextEditingController(
      text: category?['name']?.toString() ?? '',
    );

    IconData selectedIcon = category == null
        ? _categoryIcons.first
        : _stringToIcon(
            category['icon']?.toString(),
          );

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              backgroundColor: _cardColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  20,
                ),
              ),
              title: Text(
                category == null
                    ? 'Nouvelle catégorie'
                    : 'Modifier la catégorie',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _textColor,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: controller,
                      textCapitalization: TextCapitalization.sentences,
                      style: TextStyle(
                        color: _textColor,
                      ),
                      decoration: _champDecoration(
                        label: 'Nom de la catégorie',
                        hint: 'Ex : Alimentation',
                        prefixIcon: const Icon(
                          Icons.category_outlined,
                          color: _blue,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Choisir une icône',
                        style: TextStyle(
                          color: _textColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: _categoryIcons.map(
                        (icon) {
                          final selected = selectedIcon == icon;

                          return GestureDetector(
                            onTap: () {
                              setDialogState(
                                () {
                                  selectedIcon = icon;
                                },
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(
                                milliseconds: 180,
                              ),
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: selected
                                    ? _blue.withValues(
                                        alpha: 0.10,
                                      )
                                    : _chipColor,
                                borderRadius: BorderRadius.circular(
                                  11,
                                ),
                                border: Border.all(
                                  color:
                                      selected ? _blue : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                icon,
                                color:
                                    selected ? _blue : _secondaryTextColor,
                              ),
                            ),
                          );
                        },
                      ).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  child: Text(
                    'Annuler',
                    style: TextStyle(
                      color: _secondaryTextColor,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = controller.text.trim();

                    if (name.isEmpty) {
                      return;
                    }

                    Navigator.pop(
                      dialogContext,
                      {
                        'name': name,
                        'icon': selectedIcon,
                      },
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    category == null ? 'Créer' : 'Enregistrer',
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    return result;
  }

  Future<void> _choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      helpText: 'Sélectionner la date de la transaction',
      cancelText: 'Annuler',
      confirmText: 'Choisir',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: _darkMode
                ? const ColorScheme.dark(
                    primary: _blue,
                  )
                : const ColorScheme.light(
                    primary: _blue,
                    onPrimary: Colors.white,
                    surface: Colors.white,
                    onSurface: _lightText,
                  ),
          ),
          child: child!,
        );
      },
    );

    if (date == null) {
      return;
    }

    setState(() {
      _selectedDate = DateTime(
        date.year,
        date.month,
        date.day,
      );
    });
  }

  Future<void> _ajouterTransaction() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = _currentUser;

    if (user == null) {
      _afficherMessage(
        'Vous devez être connecté.',
        false,
      );
      return;
    }

    if (_selectedCategoryIds.isEmpty) {
      _afficherMessage(
        'Sélectionnez au moins une catégorie.',
        false,
      );
      return;
    }

    final amountText = _amountController.text.trim().replaceAll(',', '.');

    final amount = double.tryParse(amountText);

    if (amount == null || amount <= 0) {
      _afficherMessage(
        'Veuillez entrer un montant valide.',
        false,
      );
      return;
    }

    if (_isLoading) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    String? transactionId;

    try {
      if (_transactionType == 'expense') {
        final soldeActuel = await _calculerSolde();

        if (!mounted) return;

        if (soldeActuel == null) {
          _afficherMessage(
            'Impossible de vérifier votre solde. Réessayez.',
            false,
          );
          return;
        }

        setState(() {
          _solde = soldeActuel;
        });

        if (amount > soldeActuel) {
          _afficherMessage(
            'Solde insuffisant. Solde disponible : '
            '${_formatMoney(soldeActuel)}.',
            false,
          );
          return;
        }
      }

      final transaction = await _supabase
          .from('transactions')
          .insert({
            'user_id': user.id,
            'amount': amount,
            'type': _transactionType,
            'note': _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
            'date': _selectedDate.toIso8601String().split('T').first,
          })
          .select('id')
          .single();

      transactionId = transaction['id']?.toString();

      if (transactionId == null) {
        throw Exception(
          'ID de transaction introuvable.',
        );
      }

      await _supabase.from('transaction_categories').insert(
            _selectedCategoryIds
                .map(
                  (categoryId) => {
                    'transaction_id': transactionId,
                    'category_id': categoryId,
                  },
                )
                .toList(),
          );

      if (!mounted) return;

      _afficherMessage(
        'Transaction ajoutée avec succès.',
        true,
      );

      await Future.delayed(
        const Duration(
          milliseconds: 600,
        ),
      );

      if (!mounted) return;

      Navigator.pop(
        context,
        true,
      );
    } catch (error) {
      debugPrint(
        '========================================',
      );
      debugPrint(
        'ERREUR AJOUT TRANSACTION',
      );
      debugPrint(
        error.toString(),
      );
      debugPrint(
        '========================================',
      );

      if (transactionId != null) {
        try {
          await _supabase
              .from('transactions')
              .delete()
              .eq(
                'id',
                transactionId,
              )
              .eq(
                'user_id',
                user.id,
              );
        } catch (rollbackError) {
          debugPrint(
            'ERREUR ROLLBACK : '
            '$rollbackError',
          );
        }
      }

      if (!mounted) return;

      final detail = error.toString().toLowerCase();

      _afficherMessage(
        detail.contains('solde insuffisant')
            ? 'Solde insuffisant. Votre solde ne permet pas cette dépense.'
            : 'Impossible d’ajouter la transaction.',
        false,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _iconToString(
    IconData icon,
  ) {
    if (icon == Icons.home_outlined) {
      return 'home';
    }

    if (icon == Icons.restaurant_outlined) {
      return 'restaurant';
    }

    if (icon == Icons.directions_car_outlined) {
      return 'directions_car';
    }

    if (icon == Icons.medical_services_outlined) {
      return 'medical_services';
    }

    if (icon == Icons.sports_soccer_outlined) {
      return 'sports_soccer';
    }

    if (icon == Icons.card_giftcard_outlined) {
      return 'card_giftcard';
    }

    if (icon == Icons.shopping_cart_outlined) {
      return 'shopping_cart';
    }

    if (icon == Icons.school_outlined) {
      return 'school';
    }

    if (icon == Icons.receipt_long_outlined) {
      return 'receipt_long';
    }

    if (icon == Icons.wifi_outlined) {
      return 'wifi';
    }

    if (icon == Icons.phone_outlined) {
      return 'phone';
    }

    if (icon == Icons.movie_outlined) {
      return 'movie';
    }

    if (icon == Icons.flight_outlined) {
      return 'flight';
    }

    if (icon == Icons.work_outline) {
      return 'work';
    }

    if (icon == Icons.payments_outlined) {
      return 'payments';
    }

    if (icon == Icons.account_balance_outlined) {
      return 'account_balance';
    }

    if (icon == Icons.shopping_bag_outlined) {
      return 'shopping_bag';
    }

    if (icon == Icons.fastfood_outlined) {
      return 'fastfood';
    }

    if (icon == Icons.local_gas_station_outlined) {
      return 'local_gas_station';
    }

    return 'category';
  }

  IconData _stringToIcon(
    String? icon,
  ) {
    switch (icon) {
      case 'home':
        return Icons.home_outlined;

      case 'restaurant':
        return Icons.restaurant_outlined;

      case 'directions_car':
        return Icons.directions_car_outlined;

      case 'medical_services':
        return Icons.medical_services_outlined;

      case 'sports_soccer':
        return Icons.sports_soccer_outlined;

      case 'card_giftcard':
        return Icons.card_giftcard_outlined;

      case 'shopping_cart':
        return Icons.shopping_cart_outlined;

      case 'school':
        return Icons.school_outlined;

      case 'receipt_long':
        return Icons.receipt_long_outlined;

      case 'wifi':
        return Icons.wifi_outlined;

      case 'phone':
        return Icons.phone_outlined;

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

      case 'fastfood':
        return Icons.fastfood_outlined;

      case 'local_gas_station':
        return Icons.local_gas_station_outlined;

      default:
        return Icons.category_outlined;
    }
  }

  void _afficherMessage(
    String message,
    bool success,
  ) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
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

  String _formatDate(
    DateTime date,
  ) {
    final day = date.day.toString().padLeft(2, '0');

    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String _formatMoney(
    double amount,
  ) {
    final negatif = amount < 0;

    final rounded = amount.abs().round().toString();

    final buffer = StringBuffer();

    for (int i = 0; i < rounded.length; i++) {
      if (i > 0 && (rounded.length - i) % 3 == 0) {
        buffer.write(' ');
      }

      buffer.write(
        rounded[i],
      );
    }

    return '${negatif ? '-' : ''}${buffer.toString()} FCFA';
  }

  BoxDecoration _carteDecoration() {
    return BoxDecoration(
      color: _cardColor,
      borderRadius: BorderRadius.circular(
        18,
      ),
      border: Border.all(
        color: _borderColor,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(
            alpha: _darkMode ? 0.08 : 0.04,
          ),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  Widget _buildTypeSelector() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _inputColor,
        borderRadius: BorderRadius.circular(
          14,
        ),
        border: Border.all(
          color: _borderColor,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTypeButton(
              label: 'Dépense',
              type: 'expense',
              icon: Icons.arrow_upward_rounded,
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              label: 'Revenu',
              type: 'income',
              icon: Icons.arrow_downward_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeButton({
    required String label,
    required String type,
    required IconData icon,
  }) {
    final selected = _transactionType == type;

    final color = type == 'expense' ? _red : _green;

    return GestureDetector(
      onTap: () => _changerType(type),
      child: AnimatedContainer(
        duration: const Duration(
          milliseconds: 180,
        ),
        padding: const EdgeInsets.symmetric(
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color: selected ? Colors.white : _secondaryTextColor,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : _secondaryTextColor,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountCard() {
    String texteSolde;

    if (_isLoadingSolde) {
      texteSolde = '...';
    } else if (_solde == null) {
      texteSolde = 'indisponible';
    } else {
      texteSolde = _formatMoney(_solde!);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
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
          Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          const Text(
            'MONTANT (FCFA)',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            textAlign: TextAlign.center,
            cursorColor: Colors.white,
            onChanged: (_) {
              setState(() {});
            },
            style: const TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w800,
            ),
            decoration: const InputDecoration(
              hintText: '0',
              hintStyle: TextStyle(
                color: Colors.white54,
                fontSize: 38,
                fontWeight: FontWeight.w800,
              ),
              suffixText: ' FCFA',
              suffixStyle: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              filled: false,
              errorStyle: TextStyle(
                color: Colors.white,
                fontSize: 11,
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Entrez un montant';
              }

              final parsed = double.tryParse(
                value.trim().replaceAll(' ', '').replaceAll(',', '.'),
              );

              if (parsed == null || parsed <= 0) {
                return 'Montant invalide';
              }

              final solde = _solde;

              if (_transactionType == 'expense' &&
                  solde != null &&
                  parsed > solde) {
                return 'Solde insuffisant';
              }

              return null;
            },
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white70,
                size: 15,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Solde disponible : $texteSolde',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSoldeInsuffisantBanner() {
    final solde = _solde ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: _red.withValues(
          alpha: 0.10,
        ),
        borderRadius: BorderRadius.circular(
          12,
        ),
        border: Border.all(
          color: _red.withValues(
            alpha: 0.35,
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: _red,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Solde insuffisant. Vous ne pouvez pas dépenser plus de '
              '${_formatMoney(solde < 0 ? 0 : solde)}.',
              style: const TextStyle(
                color: _red,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySearch() {
    return TextField(
      controller: _categorySearchController,
      onChanged: (_) {
        setState(() {});
      },
      textCapitalization: TextCapitalization.sentences,
      style: TextStyle(
        color: _textColor,
      ),
      decoration: _champDecoration(
        hint: 'Rechercher une catégorie...',
        prefixIcon: Icon(
          Icons.search,
          color: _secondaryTextColor,
          size: 20,
        ),
        suffixIcon: _categorySearchController.text.isNotEmpty
            ? IconButton(
                onPressed: () {
                  _categorySearchController.clear();

                  setState(() {});
                },
                icon: Icon(
                  Icons.close,
                  color: _secondaryTextColor,
                  size: 18,
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildCategoriesSection() {
    final categories = _filteredCategories;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _carteDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedCategoryIds.isEmpty
                          ? 'Catégories'
                          : 'Catégories (${_selectedCategoryIds.length})',
                      style: TextStyle(
                        color: _textColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Vous pouvez en choisir plusieurs.',
                      style: TextStyle(
                        color: _secondaryTextColor,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: _creerCategorie,
                icon: const Icon(
                  Icons.add,
                  size: 18,
                ),
                label: const Text(
                  'Ajouter',
                ),
                style: TextButton.styleFrom(
                  foregroundColor: _blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!_isLoadingCategories && _categories.isNotEmpty)
            _buildCategorySearch(),
          const SizedBox(height: 12),
          if (_isLoadingCategories)
            const Padding(
              padding: EdgeInsets.symmetric(
                vertical: 25,
              ),
              child: Center(
                child: CircularProgressIndicator(
                  color: _blue,
                ),
              ),
            )
          else if (_categories.isEmpty)
            _buildEmptyCategories()
          else if (categories.isEmpty)
            _buildNoSearchResult()
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.15,
              ),
              itemBuilder: (context, index) {
                return _buildCategoryCard(
                  categories[index],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResult() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _inputColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            color: _secondaryTextColor,
            size: 34,
          ),
          const SizedBox(height: 8),
          Text(
            'Aucune catégorie trouvée',
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Aucune catégorie ne correspond à '
            '« ${_categorySearchController.text} ».',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _secondaryTextColor,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () {
              _categorySearchController.clear();

              setState(() {});
            },
            child: const Text(
              'Effacer la recherche',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCategories() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _inputColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(
            Icons.category_outlined,
            color: _secondaryTextColor,
            size: 34,
          ),
          const SizedBox(height: 8),
          Text(
            'Aucune catégorie',
            style: TextStyle(
              color: _textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Créez une catégorie pour commencer.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _secondaryTextColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(
    Map<String, dynamic> category,
  ) {
    final id = category['id'].toString();

    final name = category['name']?.toString() ?? 'Sans nom';

    final icon = _stringToIcon(
      category['icon']?.toString(),
    );

    final selected = _selectedCategoryIds.contains(id);

    return GestureDetector(
      onTap: () {
        _selectionnerCategorie(id);
      },
      child: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(
              milliseconds: 180,
            ),
            width: double.infinity,
            decoration: BoxDecoration(
              color: selected
                  ? _blue.withValues(
                      alpha: 0.10,
                    )
                  : _cardColor,
              borderRadius: BorderRadius.circular(
                13,
              ),
              border: Border.all(
                color: selected ? _blue : _borderColor,
                width: selected ? 1.7 : 1,
              ),
            ),
            padding: const EdgeInsets.only(
              top: 12,
              bottom: 7,
              left: 4,
              right: 4,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: selected
                        ? _blue.withValues(
                            alpha: 0.13,
                          )
                        : _chipColor,
                    borderRadius: BorderRadius.circular(
                      10,
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: selected ? _blue : _secondaryTextColor,
                  ),
                ),
                const SizedBox(
                  height: 5,
                ),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _textColor,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              color: _cardColor,
              icon: Icon(
                Icons.more_vert,
                size: 17,
                color: _secondaryTextColor,
              ),
              onSelected: (value) {
                if (value == 'edit') {
                  _modifierCategorie(
                    category,
                  );
                }

                if (value == 'delete') {
                  _supprimerCategorie(
                    category,
                  );
                }
              },
              itemBuilder: (context) {
                return [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: _blue,
                        ),
                        const SizedBox(
                          width: 8,
                        ),
                        Text(
                          'Modifier',
                          style: TextStyle(
                            color: _textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          color: _red,
                          size: 18,
                        ),
                        SizedBox(
                          width: 8,
                        ),
                        Text(
                          'Supprimer',
                          style: TextStyle(
                            color: _red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ];
              },
            ),
          ),
          if (selected)
            const Positioned(
              left: 5,
              top: 5,
              child: Icon(
                Icons.check_circle,
                color: _blue,
                size: 16,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDateSelector() {
    return InkWell(
      onTap: _choisirDate,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: _carteDecoration(),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _blue.withValues(
                  alpha: 0.10,
                ),
                borderRadius: BorderRadius.circular(
                  12,
                ),
              ),
              child: const Icon(
                Icons.calendar_today_outlined,
                color: _blue,
                size: 20,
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
                    'Date',
                    style: TextStyle(
                      color: _secondaryTextColor,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Date de la transaction',
                    style: TextStyle(
                      color: _textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              _formatDate(
                _selectedDate,
              ),
              style: TextStyle(
                color: _textColor,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(
              width: 4,
            ),
            Icon(
              Icons.chevron_right,
              color: _secondaryTextColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteField() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _carteDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Note',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _textColor,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _noteController,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            style: TextStyle(
              color: _textColor,
            ),
            decoration: _champDecoration(
              hint: 'Ajouter une note...',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    final bloque = _isLoading || _soldeInsuffisant;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: bloque ? null : _ajouterTransaction,
        style: ElevatedButton.styleFrom(
          backgroundColor: _blue,
          disabledBackgroundColor: _blue.withValues(
            alpha: 0.45,
          ),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              14,
            ),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_circle_outline,
                  ),
                  SizedBox(
                    width: 8,
                  ),
                  Text(
                    'Ajouter la transaction',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      backgroundColor: _pageDarkBackground,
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
                Container(
                  color: _backgroundColor,
                  padding: const EdgeInsets.fromLTRB(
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
                        icon: Icon(
                          Icons.arrow_back_ios_new,
                          color: _textColor,
                          size: 19,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nouvelle transaction',
                              style: TextStyle(
                                color: _textColor,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Enregistrez une dépense ou un revenu',
                              style: TextStyle(
                                color: _secondaryTextColor,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          await Future.wait([
                            _chargerCategories(),
                            _chargerSolde(),
                          ]);
                        },
                        icon: Icon(
                          Icons.refresh,
                          color: _textColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      30,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTypeSelector(),
                          const SizedBox(
                            height: 16,
                          ),
                          _buildAmountCard(),
                          if (_soldeInsuffisant) ...[
                            const SizedBox(
                              height: 10,
                            ),
                            _buildSoldeInsuffisantBanner(),
                          ],
                          const SizedBox(
                            height: 16,
                          ),
                          _buildCategoriesSection(),
                          const SizedBox(
                            height: 16,
                          ),
                          _buildDateSelector(),
                          const SizedBox(
                            height: 16,
                          ),
                          _buildNoteField(),
                          const SizedBox(
                            height: 22,
                          ),
                          _buildAddButton(),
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
    );
  }
}

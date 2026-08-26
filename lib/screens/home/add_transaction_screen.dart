import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddTransactionScreen extends StatefulWidget {
  final String initialType;

  const AddTransactionScreen({
    super.key,
    this.initialType = 'expense',
  });

  @override
  State<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState
    extends State<AddTransactionScreen> {
  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // FORMULAIRE
  // ============================================================

  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>();

  final TextEditingController _amountController =
      TextEditingController();

  final TextEditingController _noteController =
      TextEditingController();

  // Recherche catégorie
  final TextEditingController _categorySearchController =
      TextEditingController();

  // ============================================================
  // ETAT
  // ============================================================

  late String _transactionType;

  bool _isLoading = false;
  bool _isLoadingCategories = true;

  DateTime _selectedDate = DateTime.now();

  List<Map<String, dynamic>> _categories = [];

  // Une seule catégorie par transaction
  String? _selectedCategoryId;

  // ============================================================
  // COULEURS
  // ============================================================

  static const Color _background =
      Color(0xFF1E293B);

  static const Color _surface =
      Color(0xFFF8FAFC);

  static const Color _blue =
      Color(0xFF3B82F6);

  static const Color _blueDark =
      Color(0xFF1D4ED8);

  static const Color _blueLight =
      Color(0xFF60A5FA);

  static const Color _red =
      Color(0xFFEF4444);

  static const Color _green =
      Color(0xFF10B981);

  static const Color _text =
      Color(0xFF0F172A);

  static const Color _secondary =
      Color(0xFF64748B);

  static const Color _border =
      Color(0xFFE2E8F0);

  // ============================================================
  // ICONES DISPONIBLES
  // ============================================================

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

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _transactionType =
        widget.initialType == 'income'
            ? 'income'
            : 'expense';

    _chargerCategories();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _categorySearchController.dispose();

    super.dispose();
  }

  // ============================================================
  // UTILISATEUR
  // ============================================================

  User? get _currentUser =>
      _supabase.auth.currentUser;

  // ============================================================
  // CATEGORIES FILTREES PAR RECHERCHE
  // ============================================================

  List<Map<String, dynamic>> get _filteredCategories {
    final recherche =
        _categorySearchController.text
            .trim()
            .toLowerCase();

    if (recherche.isEmpty) {
      return _categories;
    }

    return _categories.where((category) {
      final name =
          category['name']
              ?.toString()
              .toLowerCase() ??
          '';

      return name.contains(recherche);
    }).toList();
  }

  // ============================================================
  // CHARGER LES CATEGORIES
  // ============================================================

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
        _categories =
            List<Map<String, dynamic>>.from(
          response,
        );

        _isLoadingCategories = false;

        if (_selectedCategoryId != null) {
          final existe = _categories.any(
            (category) =>
                category['id'].toString() ==
                _selectedCategoryId,
          );

          if (!existe) {
            _selectedCategoryId = null;
          }
        }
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

  // ============================================================
  // CHANGER DEPENSE / REVENU
  // ============================================================

  Future<void> _changerType(String type) async {
    if (_transactionType == type) {
      return;
    }

    setState(() {
      _transactionType = type;
      _selectedCategoryId = null;

      // On vide la recherche quand on change de type
      _categorySearchController.clear();
    });

    await _chargerCategories();
  }

  // ============================================================
  // SELECTION CATEGORIE
  // ============================================================

  void _selectionnerCategorie(
    String categoryId,
  ) {
    setState(() {
      if (_selectedCategoryId == categoryId) {
        _selectedCategoryId = null;
      } else {
        _selectedCategoryId = categoryId;
      }
    });
  }

  // ============================================================
  // CREER CATEGORIE
  // ============================================================

  Future<void> _creerCategorie() async {
    final result =
        await _afficherDialogueCategorie();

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

      final nouvelleCategorie =
          Map<String, dynamic>.from(response);

      setState(() {
        _categories.add(nouvelleCategorie);

        _categories.sort(
          (a, b) => a['name']
              .toString()
              .toLowerCase()
              .compareTo(
                b['name']
                    .toString()
                    .toLowerCase(),
              ),
        );

        _selectedCategoryId =
            nouvelleCategorie['id'].toString();

        // On vide la recherche pour voir la nouvelle catégorie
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

  // ============================================================
  // MODIFIER CATEGORIE
  // ============================================================

  Future<void> _modifierCategorie(
    Map<String, dynamic> category,
  ) async {
    final result =
        await _afficherDialogueCategorie(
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

    final categoryId =
        category['id'].toString();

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
        (item) =>
            item['id'].toString() !=
            categoryId,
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

  // ============================================================
  // SUPPRIMER CATEGORIE
  // ============================================================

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

    final categoryId =
        category['id'].toString();

    final categoryName =
        category['name']?.toString() ??
        'cette catégorie';

    // ==========================================================
    // CONFIRMATION
    // ==========================================================

    final confirmation =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: _red,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Supprimer la catégorie ?',
                  style: TextStyle(
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Êtes-vous sûr de vouloir supprimer '
            'la catégorie « $categoryName » ?',
            style: const TextStyle(
              color: _secondary,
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
              child: const Text(
                'Annuler',
                style: TextStyle(
                  color: _secondary,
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
              style:
                  ElevatedButton.styleFrom(
                backgroundColor: _red,
                foregroundColor:
                    Colors.white,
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

    // ==========================================================
    // VERIFIER UTILISATION
    // ==========================================================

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
              backgroundColor:
                  Colors.white,
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  20,
                ),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons.block_rounded,
                    color: _red,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Suppression impossible',
                      style: TextStyle(
                        fontWeight:
                            FontWeight.bold,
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
                style: const TextStyle(
                  color: _secondary,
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
                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor:
                        Colors.white,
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

      // ========================================================
      // SUPPRESSION
      // ========================================================

      await _supabase
          .from('categories')
          .delete()
          .eq('id', categoryId)
          .eq('user_id', user.id);

      if (!mounted) return;

      setState(() {
        _categories.removeWhere(
          (item) =>
              item['id'].toString() ==
              categoryId,
        );

        if (_selectedCategoryId ==
            categoryId) {
          _selectedCategoryId = null;
        }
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

  // ============================================================
  // DIALOGUE CATEGORIE
  // ============================================================

  Future<Map<String, dynamic>?>
      _afficherDialogueCategorie({
    Map<String, dynamic>? category,
  }) async {
    final controller =
        TextEditingController(
      text:
          category?['name']?.toString() ??
          '',
    );

    IconData selectedIcon =
        category == null
            ? _categoryIcons.first
            : _stringToIcon(
                category['icon']?.toString(),
              );

    final result =
        await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              backgroundColor:
                  Colors.white,
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  20,
                ),
              ),
              title: Text(
                category == null
                    ? 'Nouvelle catégorie'
                    : 'Modifier la catégorie',
                style: const TextStyle(
                  fontWeight:
                      FontWeight.bold,
                  color: _text,
                ),
              ),
              content:
                  SingleChildScrollView(
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    TextField(
                      controller:
                          controller,
                      textCapitalization:
                          TextCapitalization
                              .sentences,
                      decoration:
                          InputDecoration(
                        labelText:
                            'Nom de la catégorie',
                        hintText:
                            'Ex : Alimentation',
                        prefixIcon:
                            const Icon(
                          Icons
                              .category_outlined,
                          color: _blue,
                        ),
                        border:
                            OutlineInputBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                    const Align(
                      alignment:
                          Alignment.centerLeft,
                      child: Text(
                        'Choisir une icône',
                        style: TextStyle(
                          color: _text,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children:
                          _categoryIcons
                              .map(
                        (icon) {
                          final selected =
                              selectedIcon ==
                                  icon;

                          return GestureDetector(
                            onTap: () {
                              setDialogState(
                                () {
                                  selectedIcon =
                                      icon;
                                },
                              );
                            },
                            child:
                                AnimatedContainer(
                              duration:
                                  const Duration(
                                milliseconds:
                                    180,
                              ),
                              width: 46,
                              height: 46,
                              decoration:
                                  BoxDecoration(
                                color: selected
                                    ? _blue
                                        .withValues(
                                        alpha:
                                            0.10,
                                      )
                                    : const Color(
                                        0xFFF1F5F9,
                                      ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  11,
                                ),
                                border:
                                    Border.all(
                                  color: selected
                                      ? _blue
                                      : Colors
                                          .transparent,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                icon,
                                color: selected
                                    ? _blue
                                    : _secondary,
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
                  child: const Text(
                    'Annuler',
                    style: TextStyle(
                      color: _secondary,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name =
                        controller.text
                            .trim();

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
                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor:
                        Colors.white,
                  ),
                  child: Text(
                    category == null
                        ? 'Créer'
                        : 'Enregistrer',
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

  // ============================================================
  // CHOISIR DATE
  // ============================================================

  Future<void> _choisirDate() async {
    final date =
        await showDatePicker(
      context: context,
      initialDate: _selectedDate,

      // Grande plage d'années
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),

      helpText:
          'Sélectionner la date de la transaction',

      cancelText: 'Annuler',
      confirmText: 'Choisir',

      builder:
          (context, child) {
        return Theme(
          data:
              Theme.of(context).copyWith(
            colorScheme:
                const ColorScheme.light(
              primary: _blue,
              onPrimary:
                  Colors.white,
              surface: Colors.white,
              onSurface: _text,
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

  // ============================================================
  // AJOUTER TRANSACTION
  // ============================================================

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

    // ==========================================================
    // CATEGORIE
    // ==========================================================

    if (_selectedCategoryId == null) {
      _afficherMessage(
        'Sélectionnez une catégorie.',
        false,
      );
      return;
    }

    // ==========================================================
    // MONTANT
    // ==========================================================

    final amountText =
        _amountController.text
            .trim()
            .replaceAll(',', '.');

    final amount =
        double.tryParse(amountText);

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
      // ========================================================
      // 1. CREER TRANSACTION
      // ========================================================

      final transaction =
          await _supabase
              .from('transactions')
              .insert({
        'user_id': user.id,
        'amount': amount,
        'type': _transactionType,
        'note':
            _noteController.text
                    .trim()
                    .isEmpty
                ? null
                : _noteController.text
                    .trim(),
        'date': _selectedDate
            .toIso8601String()
            .split('T')
            .first,
      })
              .select('id')
              .single();

      transactionId =
          transaction['id']?.toString();

      if (transactionId == null) {
        throw Exception(
          'ID de transaction introuvable.',
        );
      }

      // ========================================================
      // 2. ASSOCIER CATEGORIE
      // ========================================================

      await _supabase
          .from('transaction_categories')
          .insert({
        'transaction_id':
            transactionId,
        'category_id':
            _selectedCategoryId,
      });

      // ========================================================
      // 3. SUCCES
      // ========================================================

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

      // ========================================================
      // ROLLBACK
      // ========================================================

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

      _afficherMessage(
        'Impossible d’ajouter la transaction.',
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

  // ============================================================
  // CONVERTIR ICON -> STRING
  // ============================================================

  String _iconToString(
    IconData icon,
  ) {
    if (icon == Icons.home_outlined) {
      return 'home';
    }

    if (icon ==
        Icons.restaurant_outlined) {
      return 'restaurant';
    }

    if (icon ==
        Icons.directions_car_outlined) {
      return 'directions_car';
    }

    if (icon ==
        Icons.medical_services_outlined) {
      return 'medical_services';
    }

    if (icon ==
        Icons.sports_soccer_outlined) {
      return 'sports_soccer';
    }

    if (icon ==
        Icons.card_giftcard_outlined) {
      return 'card_giftcard';
    }

    if (icon ==
        Icons.shopping_cart_outlined) {
      return 'shopping_cart';
    }

    if (icon ==
        Icons.school_outlined) {
      return 'school';
    }

    if (icon ==
        Icons.receipt_long_outlined) {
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

    if (icon ==
        Icons.account_balance_outlined) {
      return 'account_balance';
    }

    if (icon ==
        Icons.shopping_bag_outlined) {
      return 'shopping_bag';
    }

    if (icon ==
        Icons.fastfood_outlined) {
      return 'fastfood';
    }

    if (icon ==
        Icons.local_gas_station_outlined) {
      return 'local_gas_station';
    }

    return 'category';
  }

  // ============================================================
  // CONVERTIR STRING -> ICON
  // ============================================================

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
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor:
            success ? _green : _red,
        behavior:
            SnackBarBehavior.floating,
        margin:
            const EdgeInsets.all(16),
        shape:
            RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(12),
        ),
      ),
    );
  }

  // ============================================================
  // FORMAT DATE
  // ============================================================

  String _formatDate(
    DateTime date,
  ) {
    final day =
        date.day
            .toString()
            .padLeft(2, '0');

    final month =
        date.month
            .toString()
            .padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  // ============================================================
  // TYPE SELECTOR
  // ============================================================

  Widget _buildTypeSelector() {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color:
            const Color(0xFFEFF3F8),
        borderRadius:
            BorderRadius.circular(14),
      ),
      padding:
          const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _buildTypeButton(
              label: 'Dépense',
              type: 'expense',
              icon:
                  Icons.arrow_upward_rounded,
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              label: 'Revenu',
              type: 'income',
              icon:
                  Icons.arrow_downward_rounded,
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
    final selected =
        _transactionType == type;

    final color =
        type == 'expense'
            ? _red
            : _green;

    return GestureDetector(
      onTap: () =>
          _changerType(type),
      child: AnimatedContainer(
        duration:
            const Duration(
          milliseconds: 180,
        ),
        decoration: BoxDecoration(
          color:
              selected
                  ? color
                  : Colors.transparent,
          borderRadius:
              BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color:
                  selected
                      ? Colors.white
                      : _secondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color:
                    selected
                        ? Colors.white
                        : _secondary,
                fontWeight:
                    FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CHAMP MONTANT
  // ============================================================

  Widget _buildAmountCard() {
    final color =
        _transactionType == 'expense'
            ? _red
            : _green;

    return Container(
      width: double.infinity,
      height: 145,
      decoration: BoxDecoration(
        gradient:
            const LinearGradient(
          colors: [
            _blueDark,
            _blue,
            _blueLight,
          ],
          begin:
              Alignment.topLeft,
          end:
              Alignment.bottomRight,
        ),
        borderRadius:
            BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color:
                _blue.withValues(
              alpha: 0.25,
            ),
            blurRadius: 18,
            offset:
                const Offset(0, 8),
          ),
        ],
      ),
      padding:
          const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 13,
      ),
      child: Column(
        children: [
          const Text(
            'MONTANT (FCFA)',
            style: TextStyle(
              color:
                  Colors.white70,
              fontSize: 10,
              fontWeight:
                  FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          Expanded(
            child: Center(
              child: TextFormField(
                controller:
                    _amountController,
                keyboardType:
                    const TextInputType
                        .numberWithOptions(
                  decimal: true,
                ),
                textAlign:
                    TextAlign.center,
                cursorColor:
                    Colors.white,
                style:
                    const TextStyle(
                  color:
                      Colors.white,
                  fontSize: 40,
                  fontWeight:
                      FontWeight.w800,
                ),
                decoration:
                    const InputDecoration(
                  hintText: '0',
                  hintStyle:
                      TextStyle(
                    color:
                        Colors.white54,
                    fontSize: 40,
                    fontWeight:
                        FontWeight.w800,
                  ),
                  suffixText:
                      ' FCFA',
                  suffixStyle:
                      TextStyle(
                    color:
                        Colors.white,
                    fontSize: 15,
                    fontWeight:
                        FontWeight.w700,
                  ),
                  border:
                      InputBorder.none,
                  enabledBorder:
                      InputBorder.none,
                  focusedBorder:
                      InputBorder.none,
                  errorBorder:
                      InputBorder.none,
                  focusedErrorBorder:
                      InputBorder.none,
                  filled: false,
                  errorStyle:
                      TextStyle(
                    color:
                        Colors.white,
                    fontSize: 11,
                  ),
                ),
                validator: (value) {
                  if (value == null ||
                      value.trim().isEmpty) {
                    return 'Entrez un montant';
                  }

                  final parsed =
                      double.tryParse(
                    value
                        .trim()
                        .replaceAll(
                          ',',
                          '.',
                        ),
                  );

                  if (parsed == null ||
                      parsed <= 0) {
                    return 'Montant invalide';
                  }

                  return null;
                },
              ),
            ),
          ),
          Text(
            _transactionType ==
                    'expense'
                ? 'Dépense'
                : 'Revenu',
            style: TextStyle(
              color:
                  color.withValues(
                alpha: 0.95,
              ),
              fontSize: 11,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // RECHERCHE CATEGORIE
  // ============================================================

  Widget _buildCategorySearch() {
    return TextField(
      controller:
          _categorySearchController,
      onChanged: (_) {
        setState(() {});
      },
      textCapitalization:
          TextCapitalization.sentences,
      decoration: InputDecoration(
        hintText:
            'Rechercher une catégorie...',
        hintStyle:
            const TextStyle(
          color: _secondary,
          fontSize: 13,
        ),
        prefixIcon:
            const Icon(
          Icons.search,
          color: _secondary,
          size: 20,
        ),
        suffixIcon:
            _categorySearchController
                    .text
                    .isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _categorySearchController
                          .clear();

                      setState(() {});
                    },
                    icon:
                        const Icon(
                      Icons.close,
                      color:
                          _secondary,
                      size: 18,
                    ),
                  )
                : null,
        filled: true,
        fillColor:
            const Color(0xFFF8FAFC),
        contentPadding:
            const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 13,
        ),
        border:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            13,
          ),
          borderSide:
              const BorderSide(
            color: _border,
          ),
        ),
        enabledBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            13,
          ),
          borderSide:
              const BorderSide(
            color: _border,
          ),
        ),
        focusedBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            13,
          ),
          borderSide:
              const BorderSide(
            color: _blue,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CATEGORIES
  // ============================================================

  Widget _buildCategoriesSection() {
    final categories =
        _filteredCategories;

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(18),
        border: Border.all(
          color: _border,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Catégorie',
                  style: TextStyle(
                    color: _text,
                    fontSize: 16,
                    fontWeight:
                        FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed:
                    _creerCategorie,
                icon: const Icon(
                  Icons.add,
                  size: 18,
                ),
                label:
                    const Text(
                  'Ajouter',
                ),
                style:
                    TextButton.styleFrom(
                  foregroundColor:
                      _blue,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // ======================================================
          // RECHERCHE
          // ======================================================

          if (!_isLoadingCategories &&
              _categories.isNotEmpty)
            _buildCategorySearch(),

          const SizedBox(height: 12),

          // ======================================================
          // CHARGEMENT
          // ======================================================

          if (_isLoadingCategories)
            const Padding(
              padding:
                  EdgeInsets.symmetric(
                vertical: 25,
              ),
              child: Center(
                child:
                    CircularProgressIndicator(
                  color: _blue,
                ),
              ),
            )

          // ======================================================
          // AUCUNE CATEGORIE
          // ======================================================

          else if (_categories.isEmpty)
            _buildEmptyCategories()

          // ======================================================
          // RECHERCHE SANS RESULTAT
          // ======================================================

          else if (categories.isEmpty)
            _buildNoSearchResult()

          // ======================================================
          // LISTE DES CATEGORIES
          // ======================================================

          else
            GridView.builder(
              shrinkWrap: true,
              physics:
                  const NeverScrollableScrollPhysics(),
              itemCount:
                  categories.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.15,
              ),
              itemBuilder:
                  (context, index) {
                return _buildCategoryCard(
                  categories[index],
                );
              },
            ),
        ],
      ),
    );
  }

  // ============================================================
  // AUCUN RESULTAT RECHERCHE
  // ============================================================

  Widget _buildNoSearchResult() {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color:
            const Color(0xFFF8FAFC),
        borderRadius:
            BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            color: _secondary,
            size: 34,
          ),
          const SizedBox(height: 8),
          const Text(
            'Aucune catégorie trouvée',
            style: TextStyle(
              color: _text,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Aucune catégorie ne correspond à '
            '« ${_categorySearchController.text} ».',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _secondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () {
              _categorySearchController
                  .clear();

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

  // ============================================================
  // CATEGORIE VIDE
  // ============================================================

  Widget _buildEmptyCategories() {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color:
            const Color(0xFFF8FAFC),
        borderRadius:
            BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.category_outlined,
            color: _secondary,
            size: 34,
          ),
          const SizedBox(height: 8),
          const Text(
            'Aucune catégorie',
            style: TextStyle(
              color: _text,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Créez une catégorie pour commencer.',
            textAlign:
                TextAlign.center,
            style: TextStyle(
              color: _secondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CARTE CATEGORIE
  // ============================================================

  Widget _buildCategoryCard(
    Map<String, dynamic> category,
  ) {
    final id =
        category['id'].toString();

    final name =
        category['name']?.toString() ??
        'Sans nom';

    final icon =
        _stringToIcon(
      category['icon']?.toString(),
    );

    final selected =
        _selectedCategoryId == id;

    return GestureDetector(
      onTap: () {
        _selectionnerCategorie(id);
      },
      child: Stack(
        children: [
          AnimatedContainer(
            duration:
                const Duration(
              milliseconds: 180,
            ),
            width: double.infinity,
            decoration: BoxDecoration(
              color:
                  selected
                      ? _blue.withValues(
                          alpha: 0.10,
                        )
                      : Colors.white,
              borderRadius:
                  BorderRadius.circular(
                13,
              ),
              border: Border.all(
                color:
                    selected
                        ? _blue
                        : _border,
                width:
                    selected ? 1.7 : 1,
              ),
            ),
            padding:
                const EdgeInsets.only(
              top: 12,
              bottom: 7,
              left: 4,
              right: 4,
            ),
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration:
                      BoxDecoration(
                    color:
                        selected
                            ? _blue
                                .withValues(
                                alpha:
                                    0.13,
                              )
                            : const Color(
                                0xFFF1F5F9,
                              ),
                    borderRadius:
                        BorderRadius.circular(
                      10,
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color:
                        selected
                            ? _blue
                            : _secondary,
                  ),
                ),
                const SizedBox(
                  height: 5,
                ),
                Text(
                  name,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  textAlign:
                      TextAlign.center,
                  style: TextStyle(
                    color: _text,
                    fontSize: 10,
                    fontWeight:
                        selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          // ======================================================
          // MENU MODIFIER / SUPPRIMER
          // ======================================================

          Positioned(
            right: 0,
            top: 0,
            child:
                PopupMenuButton<String>(
              padding:
                  EdgeInsets.zero,
              icon: const Icon(
                Icons.more_vert,
                size: 17,
                color: _secondary,
              ),
              onSelected:
                  (value) {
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
              itemBuilder:
                  (context) {
                return const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(
                          Icons
                              .edit_outlined,
                          size: 18,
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
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons
                              .delete_outline,
                          color: _red,
                          size: 18,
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

          // ======================================================
          // CHECK
          // ======================================================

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

  // ============================================================
  // DATE
  // ============================================================

  Widget _buildDateSelector() {
    return GestureDetector(
      onTap: _choisirDate,
      child: Container(
        width: double.infinity,
        padding:
            const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.circular(16),
          border: Border.all(
            color: _border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration:
                  BoxDecoration(
                color:
                    _blue.withValues(
                  alpha: 0.10,
                ),
                borderRadius:
                    BorderRadius.circular(
                  11,
                ),
              ),
              child:
                  const Icon(
                Icons
                    .calendar_today_outlined,
                color: _blue,
                size: 20,
              ),
            ),
            const SizedBox(
              width: 12,
            ),
            const Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment
                        .start,
                children: [
                  Text(
                    'Date',
                    style:
                        TextStyle(
                      color:
                          _secondary,
                      fontSize: 11,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Date de la transaction',
                    style:
                        TextStyle(
                      color: _text,
                      fontSize: 14,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              _formatDate(
                _selectedDate,
              ),
              style:
                  const TextStyle(
                color: _text,
                fontSize: 14,
                fontWeight:
                    FontWeight.w800,
              ),
            ),
            const SizedBox(
              width: 4,
            ),
            const Icon(
              Icons.chevron_right,
              color: _secondary,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // NOTE
  // ============================================================

  Widget _buildNoteField() {
    return TextFormField(
      controller:
          _noteController,
      maxLines: 3,
      textCapitalization:
          TextCapitalization.sentences,
      decoration:
          InputDecoration(
        labelText: 'Note',
        hintText:
            'Ajouter une note...',
        prefixIcon:
            const Padding(
          padding:
              EdgeInsets.only(
            bottom: 38,
          ),
          child: Icon(
            Icons.note_outlined,
            color: _secondary,
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        border:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            16,
          ),
          borderSide:
              const BorderSide(
            color: _border,
          ),
        ),
        enabledBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            16,
          ),
          borderSide:
              const BorderSide(
            color: _border,
          ),
        ),
        focusedBorder:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(
            16,
          ),
          borderSide:
              const BorderSide(
            color: _blue,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BOUTON AJOUTER
  // ============================================================

  Widget _buildAddButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration:
            BoxDecoration(
          gradient:
              const LinearGradient(
            colors: [
              _blueDark,
              _blue,
            ],
          ),
          borderRadius:
              BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color:
                  _blue.withValues(
                alpha: 0.25,
              ),
              blurRadius: 14,
              offset:
                  const Offset(0, 7),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed:
              _isLoading
                  ? null
                  : _ajouterTransaction,
          style:
              ElevatedButton.styleFrom(
            backgroundColor:
                Colors.transparent,
            disabledBackgroundColor:
                Colors.transparent,
            shadowColor:
                Colors.transparent,
            shape:
                RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(
                15,
              ),
            ),
          ),
          child:
              _isLoading
                  ? const SizedBox(
                      width: 23,
                      height: 23,
                      child:
                          CircularProgressIndicator(
                        color:
                            Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment:
                          MainAxisAlignment
                              .center,
                      children: [
                        Icon(
                          Icons
                              .add_circle_outline,
                          color:
                              Colors.white,
                        ),
                        SizedBox(
                          width: 8,
                        ),
                        Text(
                          'Ajouter la transaction',
                          style:
                              TextStyle(
                            color:
                                Colors.white,
                            fontSize: 15,
                            fontWeight:
                                FontWeight.w800,
                          ),
                        ),
                      ],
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
    return Scaffold(
      backgroundColor:
          _background,

      // ========================================================
      // APP BAR
      // ========================================================

      appBar: AppBar(
        backgroundColor:
            _background,
        elevation: 0,
        centerTitle: true,
        leading:
            IconButton(
          onPressed: () {
            Navigator.pop(
              context,
            );
          },
          icon: const Icon(
            Icons.arrow_back,
            color: Colors.white,
          ),
        ),
        title: const Text(
          'Ajouter une transaction',
          style: TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight:
                FontWeight.w800,
          ),
        ),
      ),

      // ========================================================
      // BODY
      // ========================================================

      body: SafeArea(
        child: LayoutBuilder(
          builder:
              (
                context,
                constraints,
              ) {
            return SingleChildScrollView(
              child: Center(
                child: Container(
                  // ==================================================
                  // MEME LARGEUR QUE TON INTERFACE TRANSACTIONS
                  // ==================================================

                  width:
                      constraints.maxWidth,

                  constraints:
                      const BoxConstraints(
                    maxWidth: 420,
                  ),

                  decoration:
                      const BoxDecoration(
                    color: _surface,
                    borderRadius:
                        BorderRadius.vertical(
                      top:
                          Radius.circular(
                        24,
                      ),
                    ),
                  ),

                  padding:
                      const EdgeInsets.fromLTRB(
                    14,
                    18,
                    14,
                    30,
                  ),

                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .stretch,
                      children: [
                        // ==========================================
                        // TYPE
                        // ==========================================

                        _buildTypeSelector(),

                        const SizedBox(
                          height: 16,
                        ),

                        // ==========================================
                        // MONTANT
                        // ==========================================

                        _buildAmountCard(),

                        const SizedBox(
                          height: 16,
                        ),

                        // ==========================================
                        // CATEGORIES + RECHERCHE
                        // ==========================================

                        _buildCategoriesSection(),

                        const SizedBox(
                          height: 16,
                        ),

                        // ==========================================
                        // DATE
                        // ==========================================

                        _buildDateSelector(),

                        const SizedBox(
                          height: 16,
                        ),

                        // ==========================================
                        // NOTE
                        // ==========================================

                        _buildNoteField(),

                        const SizedBox(
                          height: 22,
                        ),

                        // ==========================================
                        // AJOUTER
                        // ==========================================

                        _buildAddButton(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
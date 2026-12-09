import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminCategoriesScreen extends StatefulWidget {
  const AdminCategoriesScreen({super.key});

  @override
  State<AdminCategoriesScreen> createState() =>
      _AdminCategoriesScreenState();
}

class _AdminCategoriesScreenState
    extends State<AdminCategoriesScreen> {
  final SupabaseClient _supabase =
      Supabase.instance.client;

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

  static const Color _green =
      Color(0xFF10B981);

  static const Color _red =
      Color(0xFFEF4444);

  static const Color _orange =
      Color(0xFFF59E0B);

  static const Color _text =
      Color(0xFF0F172A);

  static const Color _secondary =
      Color(0xFF64748B);

  static const Color _border =
      Color(0xFFE2E8F0);

  // ============================================================
  // ETAT
  // ============================================================

  bool _isLoading = true;

  List<Map<String, dynamic>> _categories = [];

  // ============================================================
  // INITIALISATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadCategories();
  }

  // ============================================================
  // GRADIENT
  // ============================================================

  LinearGradient get _blueGradient {
    return const LinearGradient(
      colors: [
        _blueDark,
        _blue,
        _blueLight,
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  // ============================================================
  // CHARGER LES CATEGORIES
  // ============================================================

  Future<void> _loadCategories() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final isAdmin =
          await _supabase.rpc('is_admin');

      if (isAdmin != true) {
        throw Exception('Access denied');
      }

      final response =
          await _supabase.rpc(
        'admin_get_global_categories',
      );

      final categories =
          List<Map<String, dynamic>>.from(
        response,
      );

      if (!mounted) return;

      setState(() {
        _categories = categories;
        _isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint(
        'ADMIN CATEGORIES ERROR: $error',
      );

      debugPrint(
        'STACK TRACE: $stackTrace',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Unable to load categories.',
        error: true,
      );
    }
  }

  // ============================================================
  // CREER
  // ============================================================

  Future<void> _addCategory() async {
    await _showCategoryForm();
  }

  // ============================================================
  // MODIFIER
  // ============================================================

  Future<void> _editCategory(
    Map<String, dynamic> category,
  ) async {
    await _showCategoryForm(
      category: category,
    );
  }

  // ============================================================
  // SUPPRIMER
  // ============================================================

  Future<void> _deleteCategory(
    Map<String, dynamic> category,
  ) async {
    final name =
        category['name']?.toString() ??
            'this category';

    final confirmation =
        await _showConfirmation(
      title: 'Delete category',
      message:
          'Are you sure you want to delete "$name"?',
      confirmText: 'Delete',
      confirmColor: _red,
    );

    if (!confirmation) {
      return;
    }

    try {
      await _supabase.rpc(
        'admin_delete_global_category',
        params: {
          'p_category_id':
              category['id'],
        },
      );

      if (!mounted) return;

      _showMessage(
        'Category deleted successfully.',
      );

      await _loadCategories();
    } catch (error) {
      debugPrint(
        'DELETE CATEGORY ERROR: $error',
      );

      if (!mounted) return;

      _showMessage(
        'Unable to delete this category.',
        error: true,
      );
    }
  }

  // ============================================================
  // FORMULAIRE
  // ============================================================

  Future<void> _showCategoryForm({
    Map<String, dynamic>? category,
  }) async {
    final bool isEditing =
        category != null;

    final nameController =
        TextEditingController(
      text: isEditing
          ? category['name']
                  ?.toString() ??
              ''
          : '',
    );

    final iconController =
        TextEditingController(
      text: isEditing
          ? category['icon']
                  ?.toString() ??
              ''
          : 'category',
    );

    String selectedType =
        isEditing
            ? category['type']
                    ?.toString() ??
                'expense'
            : 'expense';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor:
          Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder:
              (
            context,
            setModalState,
          ) {
            return Padding(
              padding:
                  EdgeInsets.only(
                bottom:
                    MediaQuery.of(
                  context,
                ).viewInsets.bottom,
              ),
              child:
                  Container(
                padding:
                    const EdgeInsets.all(
                  22,
                ),
                decoration:
                    const BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.vertical(
                    top:
                        Radius.circular(
                      26,
                    ),
                  ),
                ),
                child:
                    SingleChildScrollView(
                  child:
                      Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration:
                                BoxDecoration(
                              gradient:
                                  _blueGradient,
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                12,
                              ),
                            ),
                            child:
                                const Icon(
                              Icons
                                  .category_outlined,
                              color:
                                  Colors.white,
                            ),
                          ),

                          const SizedBox(
                            width: 11,
                          ),

                          Expanded(
                            child:
                                Text(
                              isEditing
                                  ? 'Edit Category'
                                  : 'New Category',
                              style:
                                  const TextStyle(
                                color:
                                    _text,
                                fontSize:
                                    19,
                                fontWeight:
                                    FontWeight
                                        .w800,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(
                        height: 22,
                      ),

                      // ==========================================
                      // NAME
                      // ==========================================

                      const Text(
                        'Category Name',
                        style:
                            TextStyle(
                          color:
                              _text,
                          fontSize:
                              12,
                          fontWeight:
                              FontWeight
                                  .w700,
                        ),
                      ),

                      const SizedBox(
                        height: 7,
                      ),

                      TextField(
                        controller:
                            nameController,
                        decoration:
                            InputDecoration(
                          hintText:
                              'e.g. Food',
                          prefixIcon:
                              const Icon(
                            Icons
                                .category_outlined,
                            size:
                                18,
                          ),
                          filled:
                              true,
                          fillColor:
                              _surface,
                          border:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              12,
                            ),
                            borderSide:
                                const BorderSide(
                              color:
                                  _border,
                            ),
                          ),
                          enabledBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              12,
                            ),
                            borderSide:
                                const BorderSide(
                              color:
                                  _border,
                            ),
                          ),
                          focusedBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              12,
                            ),
                            borderSide:
                                const BorderSide(
                              color:
                                  _blue,
                              width:
                                  1.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 16,
                      ),

                      // ==========================================
                      // ICON
                      // ==========================================

                      const Text(
                        'Icon',
                        style:
                            TextStyle(
                          color:
                              _text,
                          fontSize:
                              12,
                          fontWeight:
                              FontWeight
                                  .w700,
                        ),
                      ),

                      const SizedBox(
                        height: 7,
                      ),

                      TextField(
                        controller:
                            iconController,
                        decoration:
                            InputDecoration(
                          hintText:
                              'e.g. restaurant',
                          prefixIcon:
                              const Icon(
                            Icons
                                .emoji_emotions_outlined,
                            size:
                                18,
                          ),
                          filled:
                              true,
                          fillColor:
                              _surface,
                          border:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              12,
                            ),
                            borderSide:
                                const BorderSide(
                              color:
                                  _border,
                            ),
                          ),
                          enabledBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              12,
                            ),
                            borderSide:
                                const BorderSide(
                              color:
                                  _border,
                            ),
                          ),
                          focusedBorder:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              12,
                            ),
                            borderSide:
                                const BorderSide(
                              color:
                                  _blue,
                              width:
                                  1.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 16,
                      ),

                      // ==========================================
                      // TYPE
                      // ==========================================

                      const Text(
                        'Category Type',
                        style:
                            TextStyle(
                          color:
                              _text,
                          fontSize:
                              12,
                          fontWeight:
                              FontWeight
                                  .w700,
                        ),
                      ),

                      const SizedBox(
                        height: 7,
                      ),

                      Container(
                        decoration:
                            BoxDecoration(
                          color:
                              _surface,
                          borderRadius:
                              BorderRadius
                                  .circular(
                            12,
                          ),
                          border:
                              Border.all(
                            color:
                                _border,
                          ),
                        ),
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal:
                              12,
                        ),
                        child:
                            DropdownButtonHideUnderline(
                          child:
                              DropdownButton<
                                  String>(
                            value:
                                selectedType,
                            isExpanded:
                                true,
                            items: const [
                              DropdownMenuItem(
                                value:
                                    'expense',
                                child:
                                    Text(
                                  'Expense',
                                ),
                              ),
                              DropdownMenuItem(
                                value:
                                    'income',
                                child:
                                    Text(
                                  'Income',
                                ),
                              ),
                            ],
                            onChanged:
                                (value) {
                              if (value ==
                                  null) {
                                return;
                              }

                              setModalState(
                                () {
                                  selectedType =
                                      value;
                                },
                              );
                            },
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 24,
                      ),

                      // ==========================================
                      // BUTTON
                      // ==========================================

                      SizedBox(
                        width:
                            double.infinity,
                        height:
                            52,
                        child:
                            ElevatedButton(
                          onPressed:
                              () async {
                            final name =
                                nameController
                                    .text
                                    .trim();

                            final icon =
                                iconController
                                    .text
                                    .trim();

                            if (name
                                .isEmpty) {
                              _showMessage(
                                'Please enter a category name.',
                                error:
                                    true,
                              );
                              return;
                            }

                            // ------------------------------------
                            // Confirmation
                            // ------------------------------------

                            Navigator.pop(
                              sheetContext,
                            );

                            final confirmed =
                                await _showConfirmation(
                              title:
                                  isEditing
                                      ? 'Confirm changes'
                                      : 'Create category',
                              message:
                                  isEditing
                                      ? 'Are you sure you want to save these changes?'
                                      : 'Are you sure you want to create "$name" as a global category?',
                              confirmText:
                                  isEditing
                                      ? 'Save'
                                      : 'Create',
                              confirmColor:
                                  _blue,
                            );

                            if (!confirmed) {
                              return;
                            }

                            try {
                              if (isEditing) {
                                await _supabase
                                    .rpc(
                                  'admin_update_global_category',
                                  params:
                                      {
                                    'p_category_id':
                                        category['id'],
                                    'p_name':
                                        name,
                                    'p_icon':
                                        icon,
                                    'p_type':
                                        selectedType,
                                  },
                                );
                              } else {
                                await _supabase
                                    .rpc(
                                  'admin_create_global_category',
                                  params:
                                      {
                                    'p_name':
                                        name,
                                    'p_icon':
                                        icon,
                                    'p_type':
                                        selectedType,
                                  },
                                );
                              }

                              if (!mounted) {
                                return;
                              }

                              _showMessage(
                                isEditing
                                    ? 'Category updated successfully.'
                                    : 'Global category created successfully.',
                              );

                              await _loadCategories();
                            } catch (error) {
                              debugPrint(
                                'SAVE CATEGORY ERROR: $error',
                              );

                              if (!mounted) {
                                return;
                              }

                              _showMessage(
                                'Unable to save this category.',
                                error:
                                    true,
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
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                12,
                              ),
                            ),
                          ),
                          child:
                              Text(
                            isEditing
                                ? 'Save Changes'
                                : 'Create Category',
                            style:
                                const TextStyle(
                              fontWeight:
                                  FontWeight
                                      .bold,
                              fontSize:
                                  14,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 8,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    iconController.dispose();
  }

  // ============================================================
  // CONFIRMATION
  // ============================================================

  Future<bool> _showConfirmation({
    required String title,
    required String message,
    required String confirmText,
    required Color confirmColor,
  }) async {
    final result =
        await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) {
        return AlertDialog(
          backgroundColor:
              Colors.white,

          title:
              Text(
            title,
            style:
                const TextStyle(
              color:
                  _text,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          content:
              Text(
            message,
            style:
                const TextStyle(
              color:
                  _secondary,
              fontSize:
                  13,
              height:
                  1.4,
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
                'Cancel',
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
                backgroundColor:
                    confirmColor,
                foregroundColor:
                    Colors.white,
              ),
              child:
                  Text(
                confirmText,
              ),
            ),
          ],
        );
      },
    );

    return result == true;
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
    String message, {
    bool error = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content:
            Text(message),
        backgroundColor:
            error
                ? _red
                : _green,
        behavior:
            SnackBarBehavior
                .floating,
      ),
    );
  }

  // ============================================================
  // ICONE
  // ============================================================

  IconData _getIcon(
    String? iconName,
  ) {
    switch (
        iconName
            ?.toLowerCase()
            .trim()) {
      case 'restaurant':
      case 'food':
      case 'alimentation':
        return Icons.restaurant_outlined;

      case 'transport':
      case 'car':
        return Icons.directions_car_outlined;

      case 'home':
      case 'housing':
      case 'logement':
        return Icons.home_outlined;

      case 'bill':
      case 'facture':
        return Icons.receipt_long_outlined;

      case 'shopping':
      case 'shopping_bag':
        return Icons.shopping_bag_outlined;

      case 'health':
      case 'sante':
        return Icons
            .medical_services_outlined;

      case 'education':
        return Icons.school_outlined;

      case 'salary':
      case 'salaire':
        return Icons.attach_money;

      case 'investment':
        return Icons
            .trending_up_outlined;

      case 'freelance':
        return Icons
            .work_outline;

      case 'leisure':
      case 'loisirs':
      case 'movie':
        return Icons
            .local_movies_outlined;

      case 'insurance':
      case 'assurance':
        return Icons
            .verified_user_outlined;

      default:
        return Icons
            .category_outlined;
    }
  }

  // ============================================================
  // CATEGORY CARD
  // ============================================================

  Widget _buildCategoryCard(
    Map<String, dynamic> category,
  ) {
    final name =
        category['name']
                ?.toString() ??
            'Unnamed';

    final iconName =
        category['icon']
                ?.toString() ??
            'category';

    final type =
        category['type']
                ?.toString() ??
            'expense';

    final bool isIncome =
        type == 'income';

    final Color typeColor =
        isIncome
            ? _green
            : _red;

    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 9,
      ),
      padding:
          const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 9,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          14,
        ),
        border:
            Border.all(
          color: _border,
        ),
      ),
      child: Row(
        children: [
          // ======================================================
          // ICON
          // ======================================================

          Container(
            width: 38,
            height: 38,
            decoration:
                BoxDecoration(
              color:
                  _blue.withValues(
                alpha: 0.08,
              ),
              borderRadius:
                  BorderRadius.circular(
                11,
              ),
            ),
            child:
                Icon(
              _getIcon(iconName),
              size: 18,
              color: _blue,
            ),
          ),

          const SizedBox(
            width: 10,
          ),

          // ======================================================
          // NAME
          // ======================================================

          Expanded(
            child:
                Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow:
                      TextOverflow
                          .ellipsis,
                  style:
                      const TextStyle(
                    color:
                        _text,
                    fontSize:
                        12,
                    fontWeight:
                        FontWeight
                            .bold,
                  ),
                ),

                const SizedBox(
                  height: 3,
                ),

                Container(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration:
                      BoxDecoration(
                    color:
                        typeColor
                            .withValues(
                      alpha:
                          0.10,
                    ),
                    borderRadius:
                        BorderRadius
                            .circular(
                      10,
                    ),
                  ),
                  child:
                      Text(
                    isIncome
                        ? 'Income'
                        : 'Expense',
                    style:
                        TextStyle(
                      color:
                          typeColor,
                      fontSize:
                          7,
                      fontWeight:
                          FontWeight
                              .bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ======================================================
          // EDIT
          // ======================================================

          IconButton(
            onPressed: () =>
                _editCategory(
              category,
            ),
            padding:
                EdgeInsets.zero,
            constraints:
                const BoxConstraints(
              minWidth: 34,
              minHeight: 34,
            ),
            icon:
                const Icon(
              Icons.edit_outlined,
              size: 17,
              color:
                  _secondary,
            ),
          ),

          // ======================================================
          // DELETE
          // ======================================================

          IconButton(
            onPressed: () =>
                _deleteCategory(
              category,
            ),
            padding:
                EdgeInsets.zero,
            constraints:
                const BoxConstraints(
              minWidth: 34,
              minHeight: 34,
            ),
            icon:
                const Icon(
              Icons.delete_outline,
              size: 17,
              color:
                  _red,
            ),
          ),
        ],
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

      body: SafeArea(
        child: Center(
          child: Container(
            width:
                double.infinity,
            constraints:
                const BoxConstraints(
              maxWidth: 420,
            ),
            color:
                _surface,

            child: Column(
              children: [
                // ==================================================
                // HEADER
                // ==================================================

                Container(
                  width:
                      double.infinity,
                  padding:
                      const EdgeInsets.fromLTRB(
                    12,
                    13,
                    12,
                    15,
                  ),
                  decoration:
                      BoxDecoration(
                    gradient:
                        _blueGradient,
                    borderRadius:
                        const BorderRadius
                            .vertical(
                      bottom:
                          Radius.circular(
                        20,
                      ),
                    ),
                  ),
                  child:
                      Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          Navigator.pop(
                            context,
                          );
                        },
                        icon:
                            const Icon(
                          Icons.arrow_back,
                          color:
                              Colors.white,
                          size: 21,
                        ),
                      ),

                      const SizedBox(
                        width: 2,
                      ),

                      const Expanded(
                        child:
                            Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              'Administration',
                              style:
                                  TextStyle(
                                color:
                                    Colors.white70,
                                fontSize:
                                    9,
                              ),
                            ),
                            SizedBox(
                              height: 2,
                            ),
                            Text(
                              'Manage Categories',
                              style:
                                  TextStyle(
                                color:
                                    Colors.white,
                                fontSize:
                                    19,
                                fontWeight:
                                    FontWeight.w800,
                              ),
                            ),
                            SizedBox(
                              height: 2,
                            ),
                            Text(
                              'Global categories available to all users',
                              style:
                                  TextStyle(
                                color:
                                    Colors.white70,
                                fontSize:
                                    8,
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        onPressed:
                            _loadCategories,
                        icon:
                            const Icon(
                          Icons.refresh,
                          color:
                              Colors.white,
                          size: 20,
                        ),
                      ),

                      IconButton(
                        onPressed:
                            _addCategory,
                        icon:
                            const Icon(
                          Icons.add,
                          color:
                              Colors.white,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                ),

                // ==================================================
                // CONTENT
                // ==================================================

                Expanded(
                  child:
                      _isLoading
                          ? const Center(
                              child:
                                  CircularProgressIndicator(
                                color:
                                    _blue,
                              ),
                            )
                          : RefreshIndicator(
                              color:
                                  _blue,
                              onRefresh:
                                  _loadCategories,
                              child:
                                  SingleChildScrollView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(
                                  12,
                                  14,
                                  12,
                                  25,
                                ),
                                child:
                                    Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                  children: [
                                    // ==================================
                                    // SUMMARY
                                    // ==================================

                                    Row(
                                      children: [
                                        Expanded(
                                          child:
                                              _buildSummaryCard(
                                            title:
                                                'All Categories',
                                            value:
                                                _categories.length.toString(),
                                            icon:
                                                Icons.category_outlined,
                                            color:
                                                _blue,
                                          ),
                                        ),

                                        const SizedBox(
                                          width:
                                              8,
                                        ),

                                        Expanded(
                                          child:
                                              _buildSummaryCard(
                                            title:
                                                'Income',
                                            value:
                                                _categories.where((category) => category['type'] == 'income').length.toString(),
                                            icon:
                                                Icons.trending_up_outlined,
                                            color:
                                                _green,
                                          ),
                                        ),

                                        const SizedBox(
                                          width:
                                              8,
                                        ),

                                        Expanded(
                                          child:
                                              _buildSummaryCard(
                                            title:
                                                'Expense',
                                            value:
                                                _categories.where((category) => category['type'] == 'expense').length.toString(),
                                            icon:
                                                Icons.trending_down_outlined,
                                            color:
                                                _red,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(
                                      height:
                                          18,
                                    ),

                                    const Text(
                                      'Global Categories',
                                      style:
                                          TextStyle(
                                        color:
                                            _text,
                                        fontSize:
                                            16,
                                        fontWeight:
                                            FontWeight.bold,
                                      ),
                                    ),

                                    const SizedBox(
                                      height:
                                          4,
                                    ),

                                    const Text(
                                      'These categories are available to every user.',
                                      style:
                                          TextStyle(
                                        color:
                                            _secondary,
                                        fontSize:
                                            10,
                                      ),
                                    ),

                                    const SizedBox(
                                      height:
                                          14,
                                    ),

                                    if (_categories
                                        .isEmpty)
                                      _buildEmptyState()
                                    else
                                      ..._categories
                                          .map(
                                        _buildCategoryCard,
                                      ),

                                    const SizedBox(
                                      height:
                                          8,
                                    ),

                                    // ==================================
                                    // ADD BUTTON
                                    // ==================================

                                    SizedBox(
                                      width:
                                          double.infinity,
                                      height:
                                          50,
                                      child:
                                          ElevatedButton
                                              .icon(
                                        onPressed:
                                            _addCategory,
                                        icon:
                                            const Icon(
                                          Icons.add,
                                          size:
                                              19,
                                        ),
                                        label:
                                            const Text(
                                          'Add Global Category',
                                        ),
                                        style:
                                            ElevatedButton
                                                .styleFrom(
                                          backgroundColor:
                                              _blue,
                                          foregroundColor:
                                              Colors.white,
                                          shape:
                                              RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                      ),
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
    );
  }

  // ============================================================
  // SUMMARY CARD
  // ============================================================

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding:
          const EdgeInsets.all(10),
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
              _border,
        ),
      ),
      child:
          Column(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,
        children: [
          Container(
            width: 27,
            height: 27,
            decoration:
                BoxDecoration(
              color:
                  color.withValues(
                alpha: 0.10,
              ),
              borderRadius:
                  BorderRadius.circular(
                8,
              ),
            ),
            child:
                Icon(
              icon,
              size: 15,
              color: color,
            ),
          ),

          const SizedBox(
            height: 6,
          ),

          Text(
            value,
            style:
                const TextStyle(
              color:
                  _text,
              fontSize:
                  17,
              fontWeight:
                  FontWeight.w800,
            ),
          ),

          const SizedBox(
            height: 2,
          ),

          Text(
            title,
            maxLines: 1,
            overflow:
                TextOverflow
                    .ellipsis,
            style:
                const TextStyle(
              color:
                  _secondary,
              fontSize:
                  8,
              fontWeight:
                  FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // EMPTY
  // ============================================================

  Widget _buildEmptyState() {
    return Container(
      width:
          double.infinity,
      padding:
          const EdgeInsets.all(
        30,
      ),
      decoration:
          BoxDecoration(
        color:
            Colors.white,
        borderRadius:
            BorderRadius.circular(
          16,
        ),
        border:
            Border.all(
          color:
              _border,
        ),
      ),
      child:
          const Column(
        children: [
          Icon(
            Icons
                .category_outlined,
            size:
                48,
            color:
                Colors.black26,
          ),
          SizedBox(
            height: 10,
          ),
          Text(
            'No global categories',
            style:
                TextStyle(
              color:
                  _text,
              fontSize:
                  15,
              fontWeight:
                  FontWeight.bold,
            ),
          ),
          SizedBox(
            height: 5,
          ),
          Text(
            'Create your first global category.',
            textAlign:
                TextAlign.center,
            style:
                TextStyle(
              color:
                  _secondary,
              fontSize:
                  10,
            ),
          ),
        ],
      ),
    );
  }
}